import { sendTaskEmail } from './mailer'

export async function notifyTaskAssignee(
  task: {
    title: string
    description: string
    assigneeName: string
    assigneeEmail?: string | null
    assigneeWhatsapp?: string | null
    dueDate?: string | null
  },
  projectName: string,
  meetingTitle: string
): Promise<{ emailSent: boolean; whatsappLink: string | null }> {
  let emailSent = false
  let whatsappLink: string | null = null

  // Send email
  if (task.assigneeEmail) {
    try {
      await sendTaskEmail(
        task.assigneeEmail,
        task.assigneeName,
        task.title,
        task.description,
        task.dueDate,
        projectName,
        meetingTitle
      )
      emailSent = true
      console.log(`✅ Task email sent to ${task.assigneeEmail}`)
    } catch (e) {
      console.error(`❌ Task email failed for ${task.assigneeEmail}:`, e)
    }
  }

  // Generate WhatsApp link
  if (task.assigneeWhatsapp) {
    const cleaned = task.assigneeWhatsapp.replace(/[\s\-\(\)\+]/g, '')
    const dueDateStr = task.dueDate
      ? `\n📅 Due: ${task.dueDate}` : ''
    const message = encodeURIComponent(
      `🎯 *Task Assigned to You*\n\n` +
      `*Project:* ${projectName}\n` +
      `*Meeting:* ${meetingTitle}\n\n` +
      `*Task:* ${task.title}\n` +
      `*Details:* ${task.description}` +
      dueDateStr + '\n\n' +
      `Please complete this task on time. ✅`
    )
    whatsappLink = `https://wa.me/${cleaned}?text=${message}`
  }

  return { emailSent, whatsappLink }
}