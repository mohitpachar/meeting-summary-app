import { NextRequest, NextResponse } from 'next/server'
import { prisma } from '@/lib/prisma'
import { getUser } from '@/lib/auth'
import { notifyTaskAssignee } from '@/lib/task-notifier'

export async function POST(req: NextRequest) {
  const auth = getUser(req)
  if (!auth) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })

  const { taskId } = await req.json()

  const task = await prisma.task.findUnique({
    where: { id: taskId },
    include: {
      project: true,
      meeting: true,
    }
  })

  if (!task) return NextResponse.json({ error: 'Task not found' }, { status: 404 })

  const { emailSent, whatsappLink } = await notifyTaskAssignee(
    {
      title: task.title,
      description: task.description || '',
      assigneeName: task.assigneeName,
      assigneeEmail: task.assigneeEmail,
      assigneeWhatsapp: task.assigneeWhatsapp,
      dueDate: task.dueDate,
    },
    task.project.name,
    task.meeting.title
  )

  return NextResponse.json({ emailSent, whatsappLink, message: 'Reminder sent!' })
}