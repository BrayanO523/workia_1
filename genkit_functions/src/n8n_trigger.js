import { onDocumentWritten } from 'firebase-functions/v2/firestore';

// ---------------- Trigger: onUserCreate (n8n Integration) ----------------
export const onUserCreate = onDocumentWritten('usuarios/{userId}', async (event) => {
    const snapshot = event.data;
    if (!snapshot) {
        console.log("No data associated with the event");
        return;
    }

    // Verificar si es una creación nueva (before no existe y after sí existe)
    const beforeData = snapshot.before.data();
    const afterData = snapshot.after.data();

    if (beforeData) {
        console.log("Documento actualizado, no es creación nueva. Ignorando...");
        return;
    }

    if (!afterData) {
        console.log("Documento eliminado. Ignorando...");
        return;
    }

    const userData = afterData;
    const userId = event.params.userId;

    console.log(`[Cloud Function] Nuevo usuario creado: ${userId}`);

    try {

        const username = 'anubis';
        const password = '123456';
        const credentials = Buffer.from(`${username}:${password}`).toString('base64');

        const response = await fetch('https://chatbot523.app.n8n.cloud/webhook-test/nuevo-usuario', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
                'Authorization': `Basic ${credentials}`
            },
            body: JSON.stringify({
                userId: userId,
                email: userData.email,
                nombre: userData.nombre,
                idioma: userData.idioma,
            })
        });

        if (!response.ok) {
            const text = await response.text();
            console.error(`Error n8n: ${response.status} - ${text}`);
            return;
        }
        console.log('Datos enviados a n8n exitosamente');
    } catch (error) {
        console.error('Error enviando a n8n:', error);
    }
});
