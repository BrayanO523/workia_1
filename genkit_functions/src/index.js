
import admin from 'firebase-admin';
import { genkit } from 'genkit';
import { googleAI } from '@genkit-ai/google-genai';
import nodemailer from 'nodemailer';
import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { defineSecret } from 'firebase-functions/params';
import { z } from 'zod';

if (!admin.apps.length) admin.initializeApp();
const db = admin.firestore();

// ---------------- Secretos (v2) ----------------
// Define TODOS los secretos aquí, incluyendo el de Google y los de SMTP
const GOOGLE_API_KEY = defineSecret('GOOGLE_API_KEY');
const SMTP_USER = defineSecret('SMTP_USER');
const SMTP_PASS = defineSecret('SMTP_PASS');
const SMTP_HOST = defineSecret('SMTP_HOST'); // ej: "smtp.gmail.com"
const SMTP_PORT = defineSecret('SMTP_PORT'); // ej: "587"
const SMTP_FROM = defineSecret('SMTP_FROM'); // ej: "tu@email.com"

// Lista de todos los secretos SMTP para pasarlos a las funciones
const SMTP_SECRETS = [SMTP_USER, SMTP_PASS, SMTP_HOST, SMTP_PORT, SMTP_FROM];

/**
 * Crea un transporter de Nodemailer y una función sendEmail
 * USANDO los valores de secretos resueltos.
 * Esta función se debe llamar DENTRO de un flow o un onCall.
 */
function createEmailHandler(smtpConfig) {
  const { user, pass, host, port, from } = smtpConfig;

  if (!user || !pass || !host || !port || !from) {
    console.warn('Faltan secretos de SMTP; el envío de correo fallará.');
    // Retorna funciones no operativas para evitar fallos si no se configuran
    return {
      transporter: null,
      sendEmail: async () => {
        console.error('Intento de envío de correo sin configuración SMTP completa.');
        throw new Error('El servicio de correo no está configurado.');
      },
    };
  }

  const transporter = nodemailer.createTransport({
    host: host,
    port: Number(port),
    secure: Number(port) === 465, // true for 465
    auth: {
      user: user,
      pass: pass,
    },
  });

  const sendEmail = async (to, subject, text, html) => {
    await transporter.sendMail({ from, to, subject, text, html });
    console.log(`Correo enviado a ${to}`);
  };

  return { transporter, sendEmail };
}

// ---------------- Genkit (Google AI) ----------------
const ai = genkit({
  plugins: [googleAI()],
  //   model: 'gemini-2.5-flash' // Configura el modelo en la llamada a 'generate'
});

// Genera cuerpo de mensaje breve y cordial
function buildPrompt({ empresaNombre, clienteNombre, trabajoTitulo, fechaISO, zona }) {
  const fecha = new Date(fechaISO).toLocaleString('es-ES', {
    dateStyle: 'full',
    timeStyle: 'short',
    timeZone: zona ?? 'UTC',
  });
  return `
Eres un asistente que redacta correos profesionales y amables.
Escribe un recordatorio en español dirigido a "${empresaNombre}".

Contexto:
- Trabajo: ${trabajoTitulo}
- Cliente final: ${clienteNombre}
- Fecha/hora: ${fecha}

Requisitos:
- Asunto claro: "Recordatorio: <Trabajo> — <fecha corta>"
- Cuerpo de 6–10 líneas, cordial y profesional.
- Instrucciones simples (confirmar, dudas, reprogramar).
Devuelve SOLO el cuerpo (texto), con saltos de línea.
`.trim();
}

// ===== generateMessage (solo genera texto; NO guarda ni envía correos) =====
const GenerateFreeMessageIn = z.object({
  name: z.string().min(1),
  job: z.string().min(1),
  dateIso: z.string().min(1), // ISO 8601 desde la UI
  basePrompt: z.string().optional(),
  composedPrompt: z.string().optional(),
});

const GenerateFreeMessageOut = z.object({
  text: z.string(),
});

export const generateMessage = onCall(
  { region: 'us-central1', enforceAppCheck: false, secrets: [GOOGLE_API_KEY] },
  async (request) => {
    try {
      const input = GenerateFreeMessageIn.parse(request.data);

      const fmtFecha = (iso) =>
        new Date(iso).toLocaleString('es-ES', { dateStyle: 'full', timeStyle: 'short' });

      const builtPrompt = `
Eres un asistente que redacta mensajes profesionales y amables.

# Contexto
- Nombre: ${input.name}
- Cargo/Trabajo: ${input.job}
- Fecha: ${fmtFecha(input.dateIso)}

# Instrucción
Redacta un mensaje breve (6–10 líneas), cordial y claro.
Respeta el tono profesional y facilita acciones (confirmar, dudas, coordinar).

# Prompt base
${input.basePrompt ?? '(sin prompt base)'}
`.trim();

      const finalPrompt =
        (input.composedPrompt && input.composedPrompt.trim())
          ? input.composedPrompt.trim()
          : builtPrompt;

      const response = await ai.generate({
        model: googleAI.model('gemini-2.5-flash'), // Especificar modelo aquí
        prompt: finalPrompt,
        config: { temperature: 0.7, maxOutputTokens: 5120 },
      });

      console.log('Respuesta completa de Genkit:', JSON.stringify(response, null, 2));

      const text = response.text;
      const bodyText = (text ?? '').trim();
      if (!bodyText) throw new HttpsError('internal', 'El modelo no devolvió contenido.');

      return GenerateFreeMessageOut.parse({ text: bodyText });
    } catch (err) {
      const msg = err?.message ?? 'Error al generar el mensaje';
      console.error('Error en generateMessage:', err);
      throw new HttpsError('internal', msg);
    }
  }
);

// ---------------- Flow: generateReminder ----------------

// Definimos un objeto Zod para la configuración de SMTP que pasaremos a los flows
const SmtpConfigSchema = z.object({
  user: z.string(),
  pass: z.string(),
  host: z.string(),
  port: z.string(),
  from: z.string(),
}).optional();

const GenerateReminderIn = z.object({
  trabajoId: z.string(),
  send: z.boolean().optional(),
  overrideEmail: z.string().optional(),
  // Añadimos _smtpConfig para recibirlo desde el onCall
  _smtpConfig: SmtpConfigSchema,
});
const GenerateReminderOut = z.object({
  messageId: z.string(),
  subject: z.string(),
  body_text: z.string(),
  body_html: z.string(),
});

export const generateReminderFlow = ai.defineFlow(
  { name: 'generateReminder', inputSchema: GenerateReminderIn, outputSchema: GenerateReminderOut },
  async ({ trabajoId, send = false, overrideEmail, _smtpConfig }) => {
    // 1) Cargar trabajo + relaciones
    const tSnap = await db.collection('trabajos').doc(trabajoId).get();
    if (!tSnap.exists) throw new Error(`Trabajo ${trabajoId} no encontrado`);
    const t = tSnap.data();

    // Cargar cliente
    let cliente;
    if (t.clienteId) {
      const cSnap = await db.collection('clientes').doc(t.clienteId).get();
      cliente = cSnap.exists ? cSnap.data() : { nombre: 'Cliente' };
    } else {
      cliente = { nombre: 'Cliente' };
    }

    // Cargar empresa
    let empresa;
    if (t.empresaId) {
      const eSnap = await db.collection('empresa').doc(t.empresaId).get();
      empresa = eSnap.exists ? eSnap.data() : { nombre: 'Empresa' };
    } else {
      empresa = { nombre: 'Empresa' };
    }

    const fechaMs = (t.proxima_fecha ?? t.fechaInicio)?._seconds
      ? ((t.proxima_fecha ?? t.fechaInicio)._seconds * 1000)
      : Date.now();

    // 2) Generar con IA
    const prompt = buildPrompt({
      empresaNombre: empresa.nombre || empresa.razonSocial || 'Empresa',
      clienteNombre: cliente.nombre || '',
      trabajoTitulo: t.titulo || '',
      fechaISO: new Date(fechaMs).toISOString(),
      zona: 'America/Tegucigalpa',
    });

    const response = await ai.generate({
      model: googleAI.model('gemini-2.5-flash'),
      prompt,
      config: { temperature: 0.5, maxOutputTokens: 5120 },
    });

    console.log('Respuesta completa de Genkit (Flow):', JSON.stringify(response, null, 2));

    const text = response.text;
    const bodyText = (text ?? '').trim();
    if (!bodyText) throw new Error('El modelo no devolvió contenido para el recordatorio.');

    const bodyHtml = `<p>${bodyText.replace(/\n/g, '</p><p>')}</p>`;

    const fechaCorta = new Date(fechaMs).toLocaleDateString('es-ES');
    const subject = `Recordatorio: ${t.titulo} — ${fechaCorta}`;

    // 3) Guardar en Firestore
    const msgRef = await db.collection('mensajesIA').add({
      id_trabajo: trabajoId,
      id_empresa: t.empresaId,
      id_cliente: t.clienteId,
      subject,
      texto_sugerido: bodyText,
      body_html: bodyHtml,
      estado: send ? 'enviado' : 'pendiente',
      fecha_creacion: admin.firestore.FieldValue.serverTimestamp(),
      fecha_envio: send ? admin.firestore.FieldValue.serverTimestamp() : null,
    });

    // 4) Enviar si send=true
    if (send) {
      // Creamos el handler de email DENTRO del flow
      const { sendEmail } = createEmailHandler(_smtpConfig);

      const to = overrideEmail || empresa.email || '';
      if (!to) console.warn('Sin email de empresa; overrideEmail no provisto.');
      else await sendEmail(to, subject, bodyText, bodyHtml);
    }

    return { messageId: msgRef.id, subject, body_text: bodyText, body_html: bodyHtml };
  }
);

// ---------------- Flow: approveMessage ----------------
const ApproveIn = z.object({
  messageId: z.string(),
  overrideEmail: z.string().optional(),
  // Añadimos _smtpConfig para recibirlo desde el onCall
  _smtpConfig: SmtpConfigSchema,
});
const ApproveOut = z.object({ ok: z.boolean() });

export const approveMessageFlow = ai.defineFlow(
  { name: 'approveMessage', inputSchema: ApproveIn, outputSchema: ApproveOut },
  async ({ messageId, overrideEmail, _smtpConfig }) => {

    // Creamos el handler de email DENTRO del flow
    const { sendEmail } = createEmailHandler(_smtpConfig);

    const msgRef = db.collection('mensajesIA').doc(messageId);
    const msgSnap = await msgRef.get();
    if (!msgSnap.exists) throw new Error(`Mensaje ${messageId} no encontrado`);
    const msg = msgSnap.data();

    // email destino
    let to = overrideEmail;
    if (!to) {
      if (msg.id_empresa) {
        const eSnap2 = await db.collection('empresa').doc(msg.id_empresa).get();
        to = eSnap2.exists ? (eSnap2.data().email || '') : '';
      } else {
        to = '';
      }
    }
    const subject = msg.subject || 'Recordatorio';
    const text = msg.texto_sugerido || '';
    const html = msg.body_html || `<p>${text.replace(/\n/g, '</p><p>')}</p>`;

    if (!to) throw new Error('No se encontró email de empresa ni overrideEmail');
    await sendEmail(to, subject, text, html);

    await msgRef.update({
      estado: 'enviado',
      fecha_envio: admin.firestore.FieldValue.serverTimestamp(),
    });
    return { ok: true };
  }
);

// ---------------- Callables (Functions v2) ----------------

/**
 * Función auxiliar para empaquetar los secretos de SMTP
 * para pasarlos a los flows.
 */
function getSmtpConfigFromSecrets() {
  try {
    return {
      user: SMTP_USER.value(),
      pass: SMTP_PASS.value(),
      host: SMTP_HOST.value(),
      port: SMTP_PORT.value(),
      from: SMTP_FROM.value(),
    };
  } catch (e) {
    console.warn('Error al leer secretos SMTP, el envío de correo puede fallar.', e.message);
    return { user: '', pass: '', host: '', port: '', from: '' };
  }
}


export const generateReminder = onCall(
  // AÑADIMOS LOS SECRETOS DE SMTP
  { region: 'us-central1', enforceAppCheck: false, secrets: [GOOGLE_API_KEY, ...SMTP_SECRETS] },
  async (request) => {
    try {
      // Validamos el input original
      const input = GenerateReminderIn.omit({ _smtpConfig: true }).parse(request.data);
      // Inyectamos la config SMTP resuelta
      const smtpConfig = getSmtpConfigFromSecrets();
      return await generateReminderFlow({ ...input, _smtpConfig: smtpConfig });
    } catch (err) {
      console.error('Error en generateReminder:', err);
      throw new HttpsError('internal', err.message || 'Error al generar recordatorio');
    }
  }
);

export const approveMessage = onCall(
  // AÑADIMOS LOS SECRETOS DE SMTP
  { region: 'us-central1', enforceAppCheck: false, secrets: [GOOGLE_API_KEY, ...SMTP_SECRETS] },
  async (request) => {
    try {
      // Validamos el input original
      const input = ApproveIn.omit({ _smtpConfig: true }).parse(request.data);
      // Inyectamos la config SMTP resuelta
      const smtpConfig = getSmtpConfigFromSecrets();
      return await approveMessageFlow({ ...input, _smtpConfig: smtpConfig });
    } catch (err) {
      console.error('Error en approveMessage:', err);
      throw new HttpsError('internal', err.message || 'Error al aprobar mensaje');
    }
  }
);

// ---------------- Helper y Callable: generar recordatorios cíclicos ----------------
function startEndRange(daysAhead = 7) {
  const now = new Date();
  const end = new Date(now.getTime() + daysAhead * 24 * 60 * 60 * 1000);
  return { start: now, end };
}

const GenerateCyclicIn = z.object({
  daysAhead: z.number().int().min(1).max(60).default(7),
  limit: z.number().int().min(1).max(50).default(20),
});

const GenerateCyclicOut = z.object({
  totalMatched: z.number(),
  totalCreated: z.number(),
  items: z.array(
    z.object({
      trabajoId: z.string(),
      messageId: z.string(),
      subject: z.string(),
    })
  ),
});

export const generateCyclicReminders = onCall(
  // AÑADIMOS LOS SECRETOS DE SMTP (porque llama a generateReminderFlow)
  { region: 'us-central1', enforceAppCheck: false, secrets: [GOOGLE_API_KEY, ...SMTP_SECRETS] },
  async (request) => {
    // Inyectamos la config SMTP resuelta
    const smtpConfig = getSmtpConfigFromSecrets();

    try {
      const input = GenerateCyclicIn.parse(request.data ?? {});
      const { start, end } = startEndRange(input.daysAhead);

      const q = db
        .collection('trabajos')
        .where('esCiclico', '==', true)
        .where('proxima_fecha', '>=', admin.firestore.Timestamp.fromDate(start))
        .where('proxima_fecha', '<=', admin.firestore.Timestamp.fromDate(end))
        .limit(input.limit);

      const snap = await q.get();
      const matched = snap.docs.map((d) => ({ id: d.id, ...d.data() }));

      const results = [];
      for (const t of matched) {
        try {
          // Pasamos la config SMTP al flow
          const out = await generateReminderFlow({
            trabajoId: t.id,
            send: false,
            _smtpConfig: smtpConfig, // <--- AÑADIDO
          });
          results.push({
            trabajoId: t.id,
            messageId: out.messageId,
            subject: out.subject,
          });
        } catch (e) {
          console.error(`No se pudo generar recordatorio para trabajo ${t.id}:`, e);
        }
      }

      return GenerateCyclicOut.parse({
        totalMatched: matched.length,
        totalCreated: results.length,
        items: results,
      });
    } catch (err) {
      console.error('Error en generateCyclicReminders:', err);
      throw new HttpsError('internal', err.message || 'Error al generar recordatorios cíclicos');
    }
  }
);

export * from './n8n_trigger.js';