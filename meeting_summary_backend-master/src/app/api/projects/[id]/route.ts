import { NextRequest, NextResponse } from 'next/server'
import { prisma } from '@/lib/prisma'
import { getUser } from '@/lib/auth'

export async function DELETE(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const { id } = await params
  const auth = getUser(req)
  if (!auth) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })

  // Debug: log what we find
  const membership = await prisma.membership.findUnique({
    where: { userId_projectId: { userId: auth.userId, projectId: id } }
  })

  console.log('DELETE project - userId:', auth.userId)
  console.log('DELETE project - projectId:', id)
  console.log('DELETE project - membership:', membership)

  if (!membership) {
    return NextResponse.json({ error: 'Not a member' }, { status: 403 })
  }

  // Check admin - handle both uppercase and lowercase
  const role = membership.role?.toString().toUpperCase()
  if (role !== 'ADMIN') {
    return NextResponse.json(
      { error: `Only admins can delete. Your role: ${membership.role}` },
      { status: 403 }
    )
  }

  await prisma.project.delete({ where: { id } })
  return NextResponse.json({ ok: true })
}