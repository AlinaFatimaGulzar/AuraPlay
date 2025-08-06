const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();

exports.sendNotificationOnNewParty = functions.firestore
    .document("parties/{partyId}")
    .onCreate(async (snap, context) => {
      const newParty = snap.data();

      const payload = {
        notification: {
          title: "🎉 New Watch Party Created!",
          body: `${newParty.title || "A new party"} is now available on AuraPlay!`,
        },
        topic: "allUsers",
      };

      try {
        await admin.messaging().send(payload);
        console.log("Notification sent successfully.");
      } catch (error) {
        console.error("Error sending notification:", error);
      }
    });
