import { NextRequest, NextResponse } from 'next/server'
import { prisma } from '@/lib/prisma'
import { getUser } from '@/lib/auth'

export async function POST(req: NextRequest) {
  const auth = getUser(req)
  if (!auth) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })
  const { fcmToken } = await req.json()
  await prisma.user.update({ where: { id: auth.userId }, data: { fcmToken } })
  return NextResponse.json({ ok: true })
}