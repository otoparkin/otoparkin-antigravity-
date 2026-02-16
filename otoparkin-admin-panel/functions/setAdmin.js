const admin = require('firebase-admin');
admin.initializeApp({
  credential: admin.credential.cert(require('../backend/serviceAccountKey.json'))
});

async function setAdmin(uid) {
  try {
    await admin.auth().setCustomUserClaims(uid, { admin: true });
    console.log('✅ Admin claim başarıyla set edildi:', uid);

    // Kullanıcının claim'ini doğrula
    const user = await admin.auth().getUser(uid);
    console.log('🔍 Kullanıcı custom claims:', user.customClaims);

  } catch (error) {
    console.error('❌ Admin claim set edilemedi:', error.message);
  }
}

// BURAYA UID'Yİ YAPIŞTIR
setAdmin('HK6sTaVKSiZ7RduZZ3nVGVJZd262');