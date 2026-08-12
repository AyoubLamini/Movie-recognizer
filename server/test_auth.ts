import { OAuth2Client } from 'google-auth-library';
const client = new OAuth2Client('client_id');
client.verifyIdToken({ idToken: 'fake.token.here', audience: ['a', 'b'] })
  .catch(e => console.error(e));
