import { NextRequest, NextResponse } from 'next/server'
import { getUser } from '@/lib/auth'
import { getSignedUploadParams } from '@/lib/cloudinary'

export async function GET(req: NextRequest) {
  const auth = getUser(req)
  if (!auth) return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })

  const { searchParams } = new URL(req.url)
  const projectId = searchParams.get('projectId')
  if (!projectId) return NextResponse.json({ error: 'projectId required' }, { status: 400 })

  const params = getSignedUploadParams(projectId, auth.userId)
  return NextResponse.json(params)
}