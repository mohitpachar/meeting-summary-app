import { NextRequest, NextResponse } from 'next/server'
import { prisma } from '@/lib/prisma'
import { getUser } from '@/lib/auth'

// Get all tasks for a project or user
export async function GET(req: NextRequest) {
  const auth = getUser(req)
  if (!auth) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })

  const { searchParams } = new URL(req.url)
  const projectId = searchParams.get('projectId')
  const meetingId = searchParams.get('meetingId')

  const tasks = await prisma.task.findMany({
    where: {
      ...(projectId ? { projectId } : {}),
      ...(meetingId ? { meetingId } : {}),
    },
    orderBy: { createdAt: 'desc' }
  })

  return NextResponse.json(tasks)
}

// Update task status
export async function PATCH(req: NextRequest) {
  const auth = getUser(req)
  if (!auth) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })

  const { taskId, status } = await req.json()

  const task = await prisma.task.update({
    where: { id: taskId },
    data: { status }
  })

  return NextResponse.json(task)
}