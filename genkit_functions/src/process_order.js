const { onCall, HttpsError } = require('firebase-functions/v2/https');
const admin = require('firebase-admin');

// Initialize admin if not already initialized
if (admin.apps.length === 0) {
    admin.initializeApp();
}

/**
 * Cloud Function to process orders securely.
 * Validates stock availability and deducts inventory in a transaction.
 */
exports.createOrder = onCall(async (request) => {
    // 1. App Check Validation (Optional but recommended)
    // if (!request.app) {
    //     throw new HttpsError('failed-precondition', 'The function must be called from an App Check verified app.');
    // }

    const data = request.data;
    const { items, cliente, total } = data;

    // Basic Validation
    if (!items || !Array.isArray(items) || items.length === 0) {
        throw new HttpsError('invalid-argument', 'The function must be called with an "items" array.');
    }
    if (!cliente) {
        throw new HttpsError('invalid-argument', 'The function must be called with "cliente" data.');
    }

    const db = admin.firestore();

    try {
        const orderResult = await db.runTransaction(async (transaction) => {
            const kitRefs = [];

            // Prepare refs and read current stock
            for (const item of items) {
                // ASSUMPTION: Products are in 'kits' collection. Change if necessary.
                const kitRef = db.collection('kits').doc(item.id);
                kitRefs.push({ ref: kitRef, requestedQty: item.cantidad || item.qty || 1, name: item.nombre });
            }

            const reads = await Promise.all(kitRefs.map(k => transaction.get(k.ref)));

            // Validate Stock
            for (let i = 0; i < reads.length; i++) {
                const doc = reads[i];
                const { requestedQty, name } = kitRefs[i];

                if (!doc.exists) {
                    throw new HttpsError('not-found', `Product not found: ${name}`);
                }

                const currentStock = doc.data().stock || 0;
                if (currentStock < requestedQty) {
                    throw new HttpsError('resource-exhausted', `Insufficient stock for ${name}. Available: ${currentStock}, Requested: ${requestedQty}`);
                }

                // Stage Update
                transaction.update(kitRefs[i].ref, {
                    stock: currentStock - requestedQty
                });
            }

            // Create Order
            const orderRef = db.collection('pedidos').doc();
            const orderData = {
                items: items,
                cliente: cliente,
                total: total,
                fecha: admin.firestore.FieldValue.serverTimestamp(),
                estado: 'pendiente'
            };

            transaction.set(orderRef, orderData);

            return { orderId: orderRef.id };
        });

        console.log(`Order created successfully: ${orderResult.orderId}`);
        return { success: true, orderId: orderResult.orderId };

    } catch (error) {
        console.error("Transaction failure:", error);
        // Re-throw HttpsError as is, or wrap generic errors
        if (error instanceof HttpsError) {
            throw error;
        }
        throw new HttpsError('internal', 'Order processing failed', error.message);
    }
});
