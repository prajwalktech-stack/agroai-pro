// Script to set admin custom claim for a user
// Run this with: node scripts/set_admin.js <your-email-or-uid>

const admin = require('firebase-admin');
const serviceAccount = require('../service-account-key.json'); // You'll need to download this

admin.initializeApp({
    credential: admin.credential.cert(serviceAccount)
});

async function setAdminClaim(userIdentifier) {
    try {
        // Get user by email or UID
        let user;
        if (userIdentifier.includes('@')) {
            user = await admin.auth().getUserByEmail(userIdentifier);
        } else {
            user = await admin.auth().getUser(userIdentifier);
        }

        // Set custom admin claim
        await admin.auth().setCustomUserClaims(user.uid, { admin: true });

        console.log(`✅ Admin claim set for user: ${user.email} (${user.uid})`);
        console.log('User must log out and log in again for changes to take effect.');

        // Verify the claim was set
        const updatedUser = await admin.auth().getUser(user.uid);
        console.log('Current custom claims:', updatedUser.customClaims);

    } catch (error) {
        console.error('❌ Error setting admin claim:', error.message);
    }

    process.exit();
}

// Get user identifier from command line
const userIdentifier = process.argv[2];

if (!userIdentifier) {
    console.error('Usage: node set_admin.js <email-or-uid>');
    process.exit(1);
}

setAdminClaim(userIdentifier);
