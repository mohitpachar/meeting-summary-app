import admin from 'firebase-admin'
import { prisma } from './prisma'

if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.cert({
      projectId: process.env.FIREBASE_PROJECT_ID,
      clientEmail: process.env.FIREBASE_CLIENT_EMAIL,
      privateKey: process.env.FIREBASE_PRIVATE_KEY?.replace(/\\n/g, '\n'),
    }),
    databaseURL: process.env.FIREBASE_DATABASE_URL,
  })
}

const db = admin.database()
const messaging = admin.messaging()

export async function syncToFirebase(path: string, data: object) {
  try { await db.ref(path).set({ ...data, updatedAt: Date.now() })
  } catch (e) { console.error('Firebase sync error:', e) }
}

export async function sendPushNotification(
  token: string,
  notification: { title: string; body: string }
) {
  try { await messaging.send({ token, notification })
  } catch (e) { console.error('FCM error:', e) }
}

export async function sendPushToProjectMembers(
  projectId: string,
  notification: { title: string; body: string }
) {
  const members = await prisma.membership.findMany({
    where: { projectId },
    include: { user: { select: { fcmToken: true } } }
  })
  const tokens = members
    .map(m => m.user.fcmToken)
    .filter(Boolean) as string[]
  if (!tokens.length) return
  try { await messaging.sendEachForMulticast({ tokens, notification })
  } catch (e) { console.error('FCM multicast error:', e) }
}