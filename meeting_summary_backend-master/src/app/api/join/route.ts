import { NextRequest, NextResponse } from 'next/server'
import { prisma } from '@/lib/prisma'
import { getUser } from '@/lib/auth'

export async function POST(req: NextRequest) {
  const auth = getUser(req)
  if (!auth)
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })

  const { code, whatsapp } = await req.json()

  if (!code)
    return NextResponse.json({ error: 'Invite code required' }, { status: 400 })

  if (!whatsapp)
    return NextResponse.json(
      { error: 'WhatsApp number is required to join' }, { status: 400 })

  const cleaned = whatsapp.replace(/[\s\-\(\)\+]/g, '')
  if (cleaned.length < 10)
    return NextResponse.json(
      { error: 'Please enter a valid WhatsApp number' }, { status: 400 })

  const invite = await prisma.inviteCode.findUnique({ where: { code } })
  if (!invite)
    return NextResponse.json({ error: 'Invalid invite code' }, { status: 404 })

  if (invite.used)
    return NextResponse.json(
      { error: 'This invite code has already been used' }, { status: 410 })

  if (new Date() > invite.expiresAt)
    return NextResponse.json(
      { error: 'Invite code has expired' }, { status: 410 })

  const existing = await prisma.membership.findUnique({
    where: {
      userId_projectId: {
        userId: auth.userId, projectId: invite.projectId
      }
    }
  })
  if (existing)
    return NextResponse.json(
      { error: 'You are already a member of this project' }, { status: 409 })

  // Save whatsapp to user profile too
  await prisma.user.update({
    where: { id: auth.userId },
    data: { whatsapp: cleaned }
  })

  // Add as member with whatsapp
  await prisma.membership.create({
    data: {
      userId: auth.userId,
      projectId: invite.projectId,
      role: 'MEMBER',
      whatsapp: cleaned,
    }
  })

  await prisma.inviteCode.update({
    where: { code },
    data: { used: true }
  })

  const project = await prisma.project.findUnique({
    where: { id: invite.projectId },
    include: {
      members: {
        include: {
          user: { select: { id: true, name: true, email: true, whatsapp: true } }
        }
      },
      meetings: true,
      owner: { select: { id: true, name: true, email: true } }
    }
  })

  return NextResponse.json({
    message: 'Successfully joined project!',
    project
  })
}