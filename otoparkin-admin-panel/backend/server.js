const express = require('express');
const cors = require('cors');
const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');

// Service account dosyası kontrolü
const serviceAccountPath = path.join(__dirname, 'serviceAccountKey.json');

if (fs.existsSync(serviceAccountPath)) {
    // Service account dosyası varsa onu kullan
    const serviceAccount = require(serviceAccountPath);
    admin.initializeApp({
        credential: admin.credential.cert(serviceAccount),
        projectId: 'otoparkin'
    });
    console.log('✅ Firebase Admin SDK service account ile başlatıldı');
} else {
    // Yoksa Application Default Credentials kullan (gcloud auth ile)
    admin.initializeApp({
        projectId: 'otoparkin'
    });
    console.log('⚠️ Service account dosyası bulunamadı. Application Default Credentials kullanılıyor.');
    console.log('📌 Tam özellik için serviceAccountKey.json dosyasını backend klasörüne ekleyin.');
}

const app = express();
app.use(cors());
app.use(express.json());

// Firebase Auth'daki tüm kullanıcıları listele
app.get('/api/auth-users', async (req, res) => {
    try {
        const listUsersResult = await admin.auth().listUsers(1000);
        const users = listUsersResult.users.map(user => ({
            uid: user.uid,
            email: user.email,
            displayName: user.displayName,
            createdAt: user.metadata.creationTime,
            lastSignIn: user.metadata.lastSignInTime,
            disabled: user.disabled
        }));
        res.json({ success: true, users });
    } catch (error) {
        console.error('Kullanıcılar listelenemedi:', error);
        res.status(500).json({ success: false, error: error.message });
    }
});

// Firebase Auth'dan kullanıcı sil
app.delete('/api/auth-users/:uid', async (req, res) => {
    try {
        const { uid } = req.params;
        await admin.auth().deleteUser(uid);
        res.json({ success: true, message: 'Kullanıcı Firebase Auth\'dan silindi' });
    } catch (error) {
        console.error('Kullanıcı silinemedi:', error);
        res.status(500).json({ success: false, error: error.message });
    }
});

// Hem Firebase Auth hem Firestore'dan kullanıcı sil
app.delete('/api/users/:uid', async (req, res) => {
    try {
        const { uid } = req.params;

        // 1. Firebase Auth'dan sil
        try {
            await admin.auth().deleteUser(uid);
            console.log(`Firebase Auth'dan silindi: ${uid}`);
        } catch (authError) {
            // Auth'da bulunamasa bile devam et (zaten silinmiş olabilir)
            console.log(`Auth silme hatası (devam ediliyor): ${authError.message}`);
        }

        // 2. Firestore'dan sil
        try {
            await admin.firestore().collection('users').doc(uid).delete();
            console.log(`Firestore'dan silindi: ${uid}`);
        } catch (firestoreError) {
            console.log(`Firestore silme hatası: ${firestoreError.message}`);
        }

        res.json({ success: true, message: 'Kullanıcı tamamen silindi' });
    } catch (error) {
        console.error('Kullanıcı silinemedi:', error);
        res.status(500).json({ success: false, error: error.message });
    }
});

// Firestore'da olmayan Auth kullanıcılarını bul
app.get('/api/orphan-users', async (req, res) => {
    try {
        // Auth'daki tüm kullanıcıları al
        const authResult = await admin.auth().listUsers(1000);
        const authUsers = authResult.users;

        // Firestore'daki tüm kullanıcıları al
        const firestoreSnapshot = await admin.firestore().collection('users').get();
        const firestoreUserIds = new Set(firestoreSnapshot.docs.map(doc => doc.id));

        // Auth'da olup Firestore'da olmayan kullanıcıları bul
        const orphanUsers = authUsers
            .filter(user => !firestoreUserIds.has(user.uid))
            .map(user => ({
                uid: user.uid,
                email: user.email,
                createdAt: user.metadata.creationTime,
                lastSignIn: user.metadata.lastSignInTime
            }));

        res.json({
            success: true,
            orphanUsers,
            stats: {
                authCount: authUsers.length,
                firestoreCount: firestoreSnapshot.size,
                orphanCount: orphanUsers.length
            }
        });
    } catch (error) {
        console.error('Yetim kullanıcılar bulunamadı:', error);
        res.status(500).json({ success: false, error: error.message });
    }
});

// Otoparkları listele
app.get('/api/parkings', async (req, res) => {
    try {
        const parkingsSnapshot = await admin.firestore().collection('parkings').get();
        const parkings = [];

        parkingsSnapshot.forEach(doc => {
            parkings.push({
                name: `projects/otoparkin/databases/(default)/documents/parkings/${doc.id}`,
                fields: doc.data()
            });
        });

        res.json({
            success: true,
            documents: parkings
        });
    } catch (error) {
        console.error('Otoparklar alınamadı:', error);
        res.status(500).json({ success: false, error: error.message });
    }
});

// Bildirim gönder (FCM)
app.post('/api/send-notification', async (req, res) => {
    try {
        const { title, body, targetType, userId, data } = req.body;

        if (!title || !body) {
            return res.status(400).json({ success: false, error: 'Başlık (title) ve içerik (body) gerekli' });
        }

        console.log(`📡 Bildirim isteği alındı: "${title}" -> Target: ${targetType}`);

        // 1. Device token'ları al
        let tokensSnapshot;
        if (targetType === 'user' && userId) {
            tokensSnapshot = await admin.firestore()
                .collection('device_tokens')
                .where('userId', '==', userId)
                .get();
        } else {
            tokensSnapshot = await admin.firestore()
                .collection('device_tokens')
                .get();
        }

        if (tokensSnapshot.empty) {
            console.log('⚠️ Gönderilecek cihaz bulunamadı');
            return res.json({
                success: true,
                message: 'Gönderilecek cihaz bulunamadı',
                stats: { sent: 0, failed: 0, total: 0 }
            });
        }

        const tokens = tokensSnapshot.docs.map(doc => doc.data().token).filter(Boolean);
        console.log(`📱 ${tokens.length} adet cihaz token'ı bulundu`);

        // 2. Bildirim meta datası
        const notificationData = {
            title: title,
            body: body,
            message: body,
            ...data
        };

        let successCount = 0;
        let failureCount = 0;
        const invalidTokens = [];

        // 3. Her token için gönder
        for (const token of tokens) {
            try {
                const message = {
                    token: token,
                    notification: {
                        title: title,
                        body: body
                    },
                    data: notificationData,
                    apns: {
                        payload: {
                            aps: {
                                alert: { title, body },
                                sound: 'default',
                                badge: 1,
                                'content-available': 1,
                                'mutable-content': 1
                            }
                        },
                        headers: {
                            'apns-priority': '10',
                            'apns-push-type': 'alert'
                        }
                    }
                };

                await admin.messaging().send(message);
                successCount++;
            } catch (error) {
                failureCount++;
                console.error(`❌ Token gönderim hatası:`, error.message);

                if (error.code === 'messaging/invalid-registration-token' ||
                    error.code === 'messaging/registration-token-not-registered') {
                    invalidTokens.push(token);
                }
            }
        }

        // 4. Geçersiz tokenları temizle
        if (invalidTokens.length > 0) {
            const batch = admin.firestore().batch();
            for (const t of invalidTokens) {
                const docRef = admin.firestore().collection('device_tokens').doc(t);
                batch.delete(docRef);
            }
            await batch.commit();
            console.log(`🧹 ${invalidTokens.length} geçersiz token temizlendi.`);
        }

        // 5. Kayıt (sent_notifications)
        await admin.firestore().collection('sent_notifications').add({
            title,
            body,
            targetType,
            userId: userId || null,
            sentAt: admin.firestore.FieldValue.serverTimestamp(),
            successCount,
            failureCount,
            totalTargeted: tokens.length
        });

        res.json({
            success: true,
            message: 'Bildirimler işlendi',
            stats: {
                sent: successCount,
                failed: failureCount,
                total: tokens.length
            }
        });

    } catch (error) {
        console.error('❌ Bildirim endpoint hatası:', error);
        res.status(500).json({ success: false, error: error.message });
    }
});

// Server'ı başlat
const PORT = process.env.PORT || 3001;
app.listen(PORT, () => {
    console.log(`🚀 Admin Backend çalışıyor: http://localhost:${PORT}`);
    console.log(`
Kullanılabilir endpoint'ler:
  GET  /api/auth-users     - Firebase Auth kullanıcılarını listele
  GET  /api/orphan-users   - Firestore'da olmayan Auth kullanıcılarını bul
  DELETE /api/users/:uid   - Kullanıcıyı hem Auth hem Firestore'dan sil
    `);
});
