import nodemailer from 'nodemailer'

console.log('📧 Mailer init - EMAIL_USER:', process.env.EMAIL_USER)
console.log('📧 Mailer init - EMAIL_PASS exists:', !!process.env.EMAIL_PASS)

const transporter = nodemailer.createTransport({
  host: 'smtp.gmail.com',
  port: 587,
  secure: false,
  auth: {
    user: process.env.EMAIL_USER,
    pass: process.env.EMAIL_PASS,
  },
  debug: true,
  logger: true,
})

export async function sendInviteEmail(
  toEmail: string,
  projectName: string,
  inviteCode: string,
  adminName: string
) {
  console.log(`📧 Attempting to send invite email to: ${toEmail}`)
  console.log(`📧 Using account: ${process.env.EMAIL_USER}`)

  // Verify connection first
  try {
    await transporter.verify()
    console.log('✅ SMTP connection verified')
  } catch (e: any) {
    console.error('❌ SMTP verification failed:', e.message)
    throw e
  }

  const info = await transporter.sendMail({
    from: `"Meeting App" <${process.env.EMAIL_USER}>`,
    to: toEmail,
    subject: `You're invited to join "${projectName}"`,
    html: `
      <div style="font-family:sans-serif;max-width:480px;margin:0 auto;
        background:#0a0a0f;color:#f0f0f8;padding:32px;border-radius:16px;">
        <h1 style="color:#7c6ef7;">🎙️ Meeting App</h1>
        <p><strong>${adminName}</strong> invited you to join <strong>${projectName}</strong></p>
        <div style="background:#13131a;border:1px solid #2a2a3a;border-radius:12px;
          padding:24px;text-align:center;margin:24px 0;">
          <p style="color:#8888a8;font-size:12px;margin-bottom:8px;">YOUR INVITE CODE</p>
          <h1 style="letter-spacing:8px;color:#7c6ef7;font-size:36px;margin:0;">
            ${inviteCode}
          </h1>
        </div>
        <p style="color:#8888a8;font-size:13px;">
          Open Meeting App → Projects → tap "🔑 Join" → enter code above.
        </p>
        <p style="color:#8888a8;font-size:12px;">Expires in 7 days.</p>
      </div>
    `,
  })

  console.log('✅ Email sent! Message ID:', info.messageId)
  console.log('✅ Accepted by:', info.accepted)
  console.log('✅ Response:', info.response)
  return info
}

export async function sendMeetingEmail(
  toEmail: string,
  memberName: string,
  projectName: string,
  meetingTitle: string,
  scheduledAt: Date,
  meetLink: string
) {
  console.log(`📧 Sending meeting email to: ${toEmail}`)

  const dateStr = scheduledAt.toLocaleString('en-IN', {
    dateStyle: 'full', timeStyle: 'short',
  })

  const info = await transporter.sendMail({
    from: `"Meeting App" <${process.env.EMAIL_USER}>`,
    to: toEmail,
    subject: `📅 Meeting: ${meetingTitle} - ${projectName}`,
    html: `
      <div style="font-family:sans-serif;max-width:480px;margin:0 auto;
        background:#0a0a0f;color:#f0f0f8;padding:32px;border-radius:16px;">
        <h1 style="color:#7c6ef7;">🎙️ Meeting Scheduled</h1>
        <p>Hi ${memberName},</p>
        <p>A meeting has been scheduled in <strong>${projectName}</strong>:</p>
        <div style="background:#13131a;border:1px solid #2a2a3a;
          border-radius:12px;padding:20px;margin:20px 0;">
          <h2 style="color:#f0f0f8;margin:0 0 8px;">${meetingTitle}</h2>
          <p style="color:#8888a8;margin:0;">📅 ${dateStr}</p>
        </div>
        <a href="${meetLink}"
          style="display:block;background:#7c6ef7;color:white;text-align:center;
          padding:14px;border-radius:12px;text-decoration:none;
          font-weight:bold;font-size:16px;">
          Join Meeting
        </a>
        <p style="color:#8888a8;font-size:12px;margin-top:16px;">
          Or copy: ${meetLink}
        </p>
      </div>
    `,
  })

  console.log('✅ Meeting email sent:', info.messageId)
  return info
}

export async function sendTaskEmail(
  toEmail: string,
  memberName: string,
  taskTitle: string,
  taskDescription: string,
  dueDate: string | null | undefined,
  projectName: string,
  meetingTitle: string
) {
  console.log(`📧 Sending task email to: ${toEmail}`)

  const dueDateHtml = dueDate
    ? `<p style="color:#f7c948;font-size:14px;">📅 Due Date: <strong>${dueDate}</strong></p>`
    : ''

  const info = await transporter.sendMail({
    from: `"Meeting App" <${process.env.EMAIL_USER}>`,
    to: toEmail,
    subject: `🎯 Task Assigned: ${taskTitle} — ${projectName}`,
    html: `
      <div style="font-family:sans-serif;max-width:520px;margin:0 auto;
        background:#0a0a0f;color:#f0f0f8;padding:32px;border-radius:16px;">

        <h1 style="color:#7c6ef7;margin-bottom:4px;">🎙️ Meeting App</h1>
        <p style="color:#8888a8;margin-bottom:24px;">Task assigned from meeting</p>

        <p>Hi <strong>${memberName}</strong>,</p>
        <p>A task has been assigned to you from the meeting
          <strong>${meetingTitle}</strong> in project <strong>${projectName}</strong>.</p>

        <div style="background:#13131a;border:1px solid #2a2a3a;
          border-left:4px solid #7c6ef7;border-radius:12px;
          padding:20px;margin:20px 0;">
          <h2 style="color:#7c6ef7;margin:0 0 12px;">🎯 ${taskTitle}</h2>
          <p style="color:#f0f0f8;margin:0 0 12px;">${taskDescription}</p>
          ${dueDateHtml}
        </div>

        <div style="background:#13131a;border:1px solid #2a2a3a;
          border-radius:12px;padding:16px;margin:16px 0;">
          <p style="color:#8888a8;font-size:12px;margin:0 0 4px;">PROJECT</p>
          <p style="color:#f0f0f8;font-weight:bold;margin:0;">${projectName}</p>
        </div>

        <div style="background:#13131a;border:1px solid #2a2a3a;
          border-radius:12px;padding:16px;margin:16px 0;">
          <p style="color:#8888a8;font-size:12px;margin:0 0 4px;">FROM MEETING</p>
          <p style="color:#f0f0f8;font-weight:bold;margin:0;">${meetingTitle}</p>
        </div>

        <p style="color:#8888a8;font-size:13px;margin-top:24px;">
          Please complete this task on time. Open the Meeting App to view all your tasks.
        </p>
      </div>
    `
  })

  console.log('✅ Task email sent:', info.messageId)
  return info
}