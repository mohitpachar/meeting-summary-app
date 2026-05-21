import { NextRequest, NextResponse } from 'next/server'
import bcrypt from 'bcryptjs'
import { prisma } from '@/lib/prisma'
import { signToken } from '@/lib/auth'

export async function POST(req: NextRequest) {
  const { email, password } = await req.json()
  const user = await prisma.user.findUnique({ where: { email } })
  if (!user || !(await bcrypt.compare(password, user.password)))
    return NextResponse.json({ error: 'Invalid credentials' }, { status: 401 })

  return NextResponse.json({
    token: signToken(user.id),
    user: { id: user.id, name: user.name, email: user.email, avatar: user.avatar }
  })
}