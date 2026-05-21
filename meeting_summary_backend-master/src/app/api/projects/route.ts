import { NextRequest, NextResponse } from 'next/server'
import { prisma } from '@/lib/prisma'
import { getUser } from '@/lib/auth'

const include = {
  members: {
    include: {
      user: { select: { id: true, name: true, email: true, avatar: true } }
    }
  },
  meetings: {
    orderBy: { createdAt: 'desc' as const },
    include: {
      tasks: {  // ← include tasks with each meeting
        orderBy: { createdAt: 'asc' as const }
      }
    }
  },
  owner: { select: { id: true, name: true, email: true } }
}

export async function GET(req: NextRequest) {
  const auth = getUser(req)
  if (!auth) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })

  try {
    const projects = await prisma.project.findMany({
      where: { members: { some: { userId: auth.userId } } },
      include,
      orderBy: { createdAt: 'desc' }
    })
    return NextResponse.json(projects)
  } catch (e: any) {
    console.error('GET /api/projects error:', e.message)
    return NextResponse.json({ error: e.message }, { status: 500 })
  }
}

export async function POST(req: NextRequest) {
  const auth = getUser(req)
  if (!auth) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })

  try {
    const { name, emoji, colorValue } = await req.json()
    const project = await prisma.project.create({
      data: {
        name,
        emoji,
        colorValue: String(colorValue),
        ownerId: auth.userId,
        members: { create: { userId: auth.userId, role: 'ADMIN' } }
      },
      include
    })
    return NextResponse.json(project)
  } catch (e: any) {
    console.error('POST /api/projects error:', e.message)
    return NextResponse.json({ error: e.message }, { status: 500 })
  }
}