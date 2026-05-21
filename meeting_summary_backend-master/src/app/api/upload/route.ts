import { NextRequest, NextResponse } from 'next/server'
import { writeFile, mkdir } from 'fs/promises'
import { join } from 'path'
import { prisma } from '@/lib/prisma'
import { getUser } from '@/lib/auth'
import { analyzeMeeting } from '@/lib/gemini'
import { notifyTaskAssignee } from '@/lib/task-notifier'

const PYTHON_URL = 'http://10.215.225.119:5000'

async function transcribeAudio(buffer: Buffer, filename: string): Promise<string> {
  try {
    console.log(`🐍 Sending ${buffer.length} bytes to Python...`)
    const pythonForm = new FormData()
    pythonForm.append('file',
      new Blob([buffer], { type: 'audio/wav' }), filename)

    const res = await fetch(`${PYTHON_URL}/transcribe`, {
      method: 'POST',
      body: pythonForm,
      signal: AbortSignal.timeout(180000) // 3 min timeout
    })

    if (!res.ok) {
      console.error('❌ Python HTTP error:', res.status)
      return ''
    }

    const data = await res.json()
    console.log('🐍 Python response success:', data.success)

    if (data.success && data.text) {
      console.log(`✅ Transcript: "${data.text.substring(0, 100)}..."`)
      return data.text
    } else {
      console.error('❌ Python transcription failed:', data.error)
      return ''
    }
  } catch (e: any) {
    console.error('❌ Python connection error:', e.message)
    return ''
  }
}

export async function POST(req: NextRequest) {
  const auth = getUser(req)
  if (!auth)
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })

  const formData = await req.formData()
  const file = formData.get('file') as File | null
  const projectId = formData.get('projectId') as string
  const meetingTitle = (formData.get('title') as string) || 'Meeting Recording'
  const audioUrl = (formData.get('audioUrl') as string) || ''
  const durationMinutes = parseInt(
    (formData.get('durationMinutes') as string) || '0')

  console.log('\n========== NEW UPLOAD REQUEST ==========')
  console.log('projectId:', projectId)
  console.log('title:', meetingTitle)
  console.log('audioUrl:', audioUrl ? audioUrl.substring(0, 60) + '...' : 'none')
  console.log('file:', file ? `${file.name} (${file.size} bytes)` : 'none')

  if (!projectId)
    return NextResponse.json({ error: 'projectId required' }, { status: 400 })

  if (!file && !audioUrl)
    return NextResponse.json(
      { error: 'No file or audioUrl provided' }, { status: 400 })

  // Check membership
  const membership = await prisma.membership.findUnique({
    where: { userId_projectId: { userId: auth.userId, projectId } }
  })
  if (!membership)
    return NextResponse.json(
      { error: 'Not a member of this project' }, { status: 403 })

  let transcriptText = ''
  let savedAudioUrl = audioUrl

  // ── Case 1: Raw file uploaded directly ──────────────────
  if (file && file.size > 0) {
    console.log('📁 Processing raw file upload...')
    try {
      const bytes = await file.arrayBuffer()
      const buffer = Buffer.from(bytes)
      const uploadsDir = join(process.cwd(), 'uploads')
      await mkdir(uploadsDir, { recursive: true })
      const filename = `recording_${Date.now()}.wav`
      const filepath = join(uploadsDir, filename)
      await writeFile(filepath, buffer)
      savedAudioUrl = `/uploads/${filename}`
      transcriptText = await transcribeAudio(buffer, filename)
    } catch (e: any) {
      console.error('❌ File processing error:', e.message)
    }
  }

  // ── Case 2: Cloudinary URL → download → transcribe ──────
  else if (audioUrl && audioUrl.startsWith('http')) {
    console.log('🔗 Processing Cloudinary URL...')
    try {
      const audioRes = await fetch(audioUrl, {
        signal: AbortSignal.timeout(60000) // 1 min to download
      })

      if (!audioRes.ok) {
        console.error('❌ Cloudinary download failed:', audioRes.status)
      } else {
        const arrayBuffer = await audioRes.arrayBuffer()
        const buffer = Buffer.from(arrayBuffer)
        console.log(`✅ Downloaded ${buffer.length} bytes from Cloudinary`)

        if (buffer.length > 5000) { // at least 5KB
          transcriptText = await transcribeAudio(buffer, 'cloudinary_audio.wav')
        } else {
          console.warn('⚠️ Audio file too small, likely empty recording')
        }
      }
    } catch (e: any) {
      console.error('❌ Cloudinary download error:', e.message)
    }
  }

  console.log(`📝 Final transcript length: ${transcriptText.length} chars`)

  // Get project members for Gemini context
  const members = await prisma.membership.findMany({
    where: { projectId },
    include: {
      user: { select: { id: true, name: true, email: true } }
    }
  })
  const memberNames = members.map(m => m.user.name)

  // Save meeting to DB
  const meeting = await prisma.meeting.create({
    data: {
      title: meetingTitle,
      projectId,
      recordedBy: auth.userId,
      audioUrl: savedAudioUrl,
      durationMinutes,
      transcription: transcriptText,
    }
  })

  console.log('✅ Meeting saved:', meeting.id)

  // ── Gemini Analysis ──────────────────────────────────────
  if (transcriptText.length > 30) {
    try {
      console.log('🤖 Running Gemini analysis...')
      const analysis = await analyzeMeeting(transcriptText, memberNames)

      const summaryWithKeys = JSON.stringify({
        summary: analysis.summary,
        keyPoints: analysis.keyPoints
      })

      await prisma.meeting.update({
        where: { id: meeting.id },
        data: { summary: summaryWithKeys }
      })

      console.log(`✅ ${analysis.tasks.length} tasks found`)

      const whatsappLinks: string[] = []
      const project = await prisma.project.findUnique({
        where: { id: projectId }
      })

      for (const task of analysis.tasks) {
        console.log(`🎯 Task: "${task.title}" → ${task.assigneeName}`)

        // Match assignee to project member
        const matchedMember = members.find(m =>
          m.user.name.toLowerCase().includes(
            task.assigneeName.toLowerCase()) ||
          task.assigneeName.toLowerCase().includes(
            m.user.name.toLowerCase())
        )

        // Get whatsapp from membership
        const membershipRecord = matchedMember
          ? await prisma.membership.findUnique({
              where: {
                userId_projectId: {
                  userId: matchedMember.user.id,
                  projectId
                }
              }
            })
          : null

        // Save task
        await prisma.task.create({
          data: {
            meetingId: meeting.id,
            projectId,
            title: task.title,
            description: task.description || '',
            assigneeName: task.assigneeName,
            assigneeEmail: matchedMember?.user.email || null,
            assigneeWhatsapp: membershipRecord?.whatsapp || null,
            dueDate: task.dueDate || null,
            status: 'pending',
          }
        })

        // Send notifications
        const { whatsappLink } = await notifyTaskAssignee(
          {
            title: task.title,
            description: task.description,
            assigneeName: task.assigneeName,
            assigneeEmail: matchedMember?.user.email,
            assigneeWhatsapp: membershipRecord?.whatsapp,
            dueDate: task.dueDate,
          },
          project?.name || 'Project',
          meetingTitle
        )

        if (whatsappLink) whatsappLinks.push(whatsappLink)
      }

      console.log('========================================\n')
      return NextResponse.json({
        success: true,
        meeting,
        summary: analysis.summary,
        keyPoints: analysis.keyPoints,
        tasks: analysis.tasks,
        whatsappLinks,
        message: `✅ ${analysis.tasks.length} tasks extracted and notifications sent!`
      })

    } catch (e: any) {
      console.error('❌ Gemini error:', e.message)
    }
  }

  console.log('========================================\n')
  return NextResponse.json({
    success: true,
    meeting,
    summary: null,
    tasks: [],
    whatsappLinks: [],
    message: transcriptText.length === 0
      ? '⚠️ Meeting saved. Python transcription server may be offline.'
      : '⚠️ Meeting saved. Transcript too short for AI analysis.'
  })
}