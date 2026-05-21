import { NextRequest, NextResponse } from 'next/server'
import { prisma } from '@/lib/prisma'
import { getUser } from '@/lib/auth'
import { sendInviteEmail } from '@/lib/mailer'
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
  if (membership?.role !== 'ADMIN')
    return NextResponse.json({ error: 'Only admins can invite' }, { status: 403 })

  const { emails, whatsappNumbers } = await req.json()

  const code = 'MTG-' + uuidv4().substring(0, 4).toUpperCase()
  const expiresAt = new Date()
  expiresAt.setDate(expiresAt.getDate() + 7)

  await prisma.inviteCode.create({
    data: { code, projectId, createdBy: auth.userId, expiresAt }
  })

  const project = await prisma.project.findUnique({ where: { id: projectId } })
  const admin = await prisma.user.findUnique({ where: { id: auth.userId } })

  const emailErrors: string[] = []
  if (emails && emails.length > 0) {
    for (const email of emails) {
      try {
        await sendInviteEmail(email, project!.name, code, admin!.name)
      } catch (e) {
        emailErrors.push(email)
      }
    }
  }

  const whatsappLinks = (whatsappNumbers || []).map((num: string) => {
    const cleaned = num.replace(/[\s\-\(\)\+]/g, '')
    const message = encodeURIComponent(
      `Hi! ${admin!.name} invited you to join "${project!.name}" on Meeting App.\n\nYour invite code: *${code}*\n\nEnter this code in Projects → 🔑 Join.\n\nExpires in 7 days.`
    )
    return `https://wa.me/${cleaned}?text=${message}`
  })

  return NextResponse.json({ code, expiresAt, whatsappLinks, emailErrors })
}