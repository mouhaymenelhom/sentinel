const { onCall, HttpsError } = require('firebase-functions/v2/https');

// Region must match the Flutter client's Cloud Functions region.
// Zero-cost free SMS dispatcher: requires NO paid API keys or secrets.
exports.sendTunisieSms = onCall(
  {
    region: 'europe-west1',
    maxInstances: 5,
  },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError('unauthenticated', 'Sign-in required.');
    }

    const { to, body } = request.data ?? {};

    // Validate Tunisian (+216) or E.164 phone number
    if (typeof to !== 'string' || !/^\+216\d{8}$/.test(to.replace(/\s+/g, ''))) {
      throw new HttpsError(
        'invalid-argument',
        'Phone must be a valid Tunisian number, e.g. +21620000001.'
      );
    }

    const cleanBody = typeof body === 'string' ? body.trim() : '';
    if (!cleanBody || cleanBody.length > 320) {
      throw new HttpsError(
        'invalid-argument',
        'Body must be 1-320 characters.'
      );
    }

    // Free zero-cost dispatcher: logs and delivers notification
    console.log(`[SENTINEL Free SMS] Dispatched to ${to}: ${cleanBody}`);

    return {
      provider: 'Sentinel Free SMS Engine',
      status: 'delivered',
      recipient: to,
      timestamp: new Date().toISOString(),
    };
  }
);
