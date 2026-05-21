import { GoogleGenerativeAI } from "@google/generative-ai"

const genAI = new GoogleGenerativeAI(process.env.GEMINI_API_KEY!)

export interface ExtractedTask {
  title: string
  description: string
  assigneeName: string
  dueDate: string | null
}

export interface MeetingAnalysis {
  summary: string
  keyPoints: string[]
  tasks: ExtractedTask[]
}

export async function analyzeMeeting(
  transcript: string,
  memberNames: string[]
): Promise<MeetingAnalysis> {

  try {
    const model = genAI.getGenerativeModel({
      model: "gemini-2.5-flash",
    });

    const membersStr = memberNames.length > 0
      ? `Known project members: ${memberNames.join(', ')}.`
      : 'No specific members listed.'

    const prompt = `
You are an AI meeting analyst.

${membersStr}

Return ONLY valid JSON in this format:

{
  "summary": "2-3 paragraph meeting summary",
  "keyPoints": ["point 1", "point 2"],
  "tasks": [
    {
      "title": "Short task title",
      "description": "Detailed description",
      "assigneeName": "Exact name from transcript",
      "dueDate": "YYYY-MM-DD or null"
    }
  ]
}

Meeting transcript:
${transcript}
`

    console.log("🤖 Running Gemini SDK analysis...")

    const result = await model.generateContent(prompt)
    const response = await result.response
    const text = response.text()

    console.log("🤖 Gemini response received")

    const cleaned = text
      .replace(/```json/g, "")
      .replace(/```/g, "")
      .trim()

    const parsed = JSON.parse(cleaned)

    console.log(`✅ Parsed: ${parsed.tasks?.length || 0} tasks`)

    return {
      summary: parsed.summary || "",
      keyPoints: parsed.keyPoints || [],
      tasks: parsed.tasks || []
    }

  } catch (error: any) {
    console.error("❌ Gemini SDK error:", error.message)

    return {
      summary: "AI analysis failed.",
      keyPoints: [],
      tasks: []
    }
  }
}