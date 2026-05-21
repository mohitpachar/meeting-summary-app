import { NextRequest, NextResponse } from 'next/server'
import { prisma } from '@/lib/prisma'
import { getUser } from '@/lib/auth'
import { syncToFirebase, sendPushToProjectMembers } from '@/lib/firebase-admin'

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
    return NextResponse.json({ error: 'Viewers cannot add meetings' }, { status: 403 })

  const { title, audioUrl, durationMinutes, summary } = await req.json()

  // 1️⃣ Create Meeting with summary
  const meeting = await prisma.meeting.create({
    data: {
      title,
      audioUrl,
      durationMinutes,
      summary, // make sure summary field exists in schema
      projectId,
      recordedBy: auth.userId
    }
  })

  // 2️⃣ Extract tasks from summary
  let extractedTasks: string[] = []

  if (summary) {
    try {
      const parsed = typeof summary === 'string'
        ? JSON.parse(summary)
        : summary

      extractedTasks = parsed?.tasks || []
    } catch {
      extractedTasks = []
    }
  }

  // 3️⃣ Save tasks automatically
  if (extractedTasks.length > 0) {
    await prisma.task.createMany({
      data: extractedTasks.map((task: any) => ({
        meetingId: meeting.id,
        projectId: projectId,

        title: typeof task === 'string' ? task : task.title,
        description:
          typeof task === 'object' ? task.description ?? null : null,

        // REQUIRED FIELD
        assigneeName:
          typeof task === 'object'
            ? task.assigneeName ?? "Unassigned"
            : "Unassigned",

        assigneeEmail:
          typeof task === 'object' ? task.assigneeEmail ?? null : null,

        assigneeWhatsapp:
          typeof task === 'object' ? task.assigneeWhatsapp ?? null : null,

        dueDate:
          typeof task === 'object' ? task.dueDate ?? null : null,

        // MATCH SCHEMA DEFAULT
        status: "pending"
      }))
    })
  }

  // 4️⃣ Sync meeting to Firebase
  await syncToFirebase(`projects/${projectId}/meetings/${meeting.id}`, meeting)

  // 5️⃣ Send push notification
  await sendPushToProjectMembers(projectId, {
    title: 'New recording added',
    body: `"${title}" was added to the project`,
  })

  return NextResponse.json({
    ...meeting,
    tasksCreated: extractedTasks.length
  })
}