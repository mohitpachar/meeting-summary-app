import { NextRequest, NextResponse } from 'next/server'
import { prisma } from '@/lib/prisma'
import { getUser } from '@/lib/auth'
import { sendPushNotification } from '@/lib/firebase-admin'

async function isAdmin(userId: string, projectId: string) {
  const m = await prisma.membership.findUnique({
    where: { userId_projectId: { userId, projectId } }
  })
  return m?.role === 'ADMIN'
}

export async function POST(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const { id: projectId } = await params
  const auth = getUser(req)
  if (!auth) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })
  if (!(await isAdmin(auth.userId, projectId)))
    return NextResponse.json({ error: 'Admins only' }, { status: 403 })

  const { email, role, whatsapp } = await req.json()
  const user = await prisma.user.findUnique({ where: { email } })
  if (!user)
    return NextResponse.json({ error: 'User not found — they must register first' }, { status: 404 })

  const membership = await prisma.membership.create({
    data: { userId: user.id, projectId, role: role || 'MEMBER', whatsapp },
    include: { user: { select: { id: true, name: true, email: true, avatar: true } } }
  })

  if (user.fcmToken) {
    const project = await prisma.project.findUnique({ where: { id: projectId } })
    await sendPushNotification(user.fcmToken, {
      title: `Added to ${project?.name}`,
      body: `You have been added as ${role || 'member'}`,
    })
  }
  return NextResponse.json(membership)
}

export async function PATCH(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const { id: projectId } = await params
  const auth = getUser(req)
  if (!auth) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })
  if (!(await isAdmin(auth.userId, projectId)))
    return NextResponse.json({ error: 'Admins only' }, { status: 403 })

  const { userId, role } = await req.json()
  const updated = await prisma.membership.update({
    where: { userId_projectId: { userId, projectId } },
    data: { role }
  })
  return NextResponse.json(updated)
}

export async function DELETE(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const { id: projectId } = await params
  const auth = getUser(req)
  if (!auth) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })
  if (!(await isAdmin(auth.userId, projectId)))
    return NextResponse.json({ error: 'Admins only' }, { status: 403 })

  const { searchParams } = new URL(req.url)
  const userId = searchParams.get('userId')!
  await prisma.membership.delete({
    where: { userId_projectId: { userId, projectId } }
  })
  return NextResponse.json({ ok: true })
}