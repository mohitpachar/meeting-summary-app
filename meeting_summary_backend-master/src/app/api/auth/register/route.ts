import { NextRequest, NextResponse } from 'next/server'
import bcrypt from 'bcryptjs'
import { prisma } from '@/lib/prisma'
import { signToken } from '@/lib/auth'

export async function POST(req: NextRequest) {
  const { name, email, password, whatsapp } = await req.json()

  if (!name || !email || !password || !whatsapp)
    return NextResponse.json(
      { error: 'Name, email, password and WhatsApp number are all required' },
      { status: 400 }
    )

  // Validate whatsapp format
  const cleaned = whatsapp.replace(/[\s\-\(\)\+]/g, '')
  if (cleaned.length < 10)
    return NextResponse.json(
      { error: 'Please enter a valid WhatsApp number' },
      { status: 400 }
    )

  const exists = await prisma.user.findUnique({ where: { email } })
  if (exists)
    return NextResponse.json(
      { error: 'Email already registered' }, { status: 409 })

  const waExists = await prisma.user.findUnique({ where: { whatsapp: cleaned } })
  if (waExists)
    return NextResponse.json(
      { error: 'WhatsApp number already registered' }, { status: 409 })

  const hashed = await bcrypt.hash(password, 10)
  const user = await prisma.user.create({
    data: { name, email, password: hashed, whatsapp: cleaned },
    select: { id: true, name: true, email: true, whatsapp: true, avatar: true }
  })

  return NextResponse.json({ token: signToken(user.id), user })
}