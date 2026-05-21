import { NextRequest, NextResponse } from 'next/server'
import { prisma } from '@/lib/prisma'
import { getUser } from '@/lib/auth'
import { sendMeetingEmail } from '@/lib/mailer'
import { sendPushToProjectMembers } from '@/lib/firebase-admin'
import { v4 as uuidv4 } from 'uuid'

export async function POST(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const { id: projectId } = await params
  const auth = getUser(req)
  if (!auth) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })

  const membership = await prisma.membership.findUnique({
    where: { userId_projectId: { userId: auth.userId, projectId } }
  })
  if (!membership)
    return NextResponse.json({ error: 'Not a member' }, { status: 403 })
  if (membership.role === 'VIEWER')
    return NextResponse.json({ error: 'Viewers cannot schedule meetings' }, { status: 403 })

  const { title, scheduledAt } = await req.json()
  const roomId = uuidv4().substring(0, 8)
  const meetLink = `https://meet.jit.si/MeetingApp-${roomId}`

  const meeting = await prisma.scheduledMeeting.create({
    data: { title, projectId, scheduledAt: new Date(scheduledAt), meetLink, createdBy: auth.userId }
  })

  const members = await prisma.membership.findMany({
    where: { projectId },
    include: { user: { select: { name: true, email: true, fcmToken: true } } }
  })
  const project = await prisma.project.findUnique({ where: { id: projectId } })

  for (const m of members) {
    try {
      await sendMeetingEmail(m.user.email, m.user.name, project!.name,
          title, new Date(scheduledAt), meetLink)
    } catch (e) {
      console.error(`Email failed for ${m.user.email}:`, e)
    }
  }

  await sendPushToProjectMembers(projectId, {
    title: `📅 Meeting Scheduled: ${title}`,
    body: `Join at the scheduled time. Check your email for the link.`,
  })

  return NextResponse.json(meeting)
}

export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const { id: projectId } = await params
  const auth = getUser(req)
  if (!auth) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })

  const meetings = await prisma.scheduledMeeting.findMany({
    where: { projectId },
    orderBy: { scheduledAt: 'asc' }
  })
  return NextResponse.json(meetings)
}