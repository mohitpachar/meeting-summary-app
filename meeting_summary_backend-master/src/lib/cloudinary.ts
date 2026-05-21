import { v2 as cloudinary } from 'cloudinary'

cloudinary.config({
  cloud_name: process.env.CLOUDINARY_CLOUD_NAME,
  api_key: process.env.CLOUDINARY_API_KEY,
  api_secret: process.env.CLOUDINARY_API_SECRET,
})

export async function uploadAudio(
  fileBuffer: Buffer,
  fileName: string,
  projectId: string,
  userId: string
): Promise<string> {
  return new Promise((resolve, reject) => {
    const uploadStream = cloudinary.uploader.upload_stream(
      {
        resource_type: 'video', // Cloudinary uses 'video' for audio files
        folder: `recordings/${userId}/${projectId}`,
        public_id: fileName,
        format: 'wav',
        overwrite: false,
      },
      (error, result) => {
        if (error || !result) return reject(error)
        resolve(result.secure_url)
      }
    )
    uploadStream.end(fileBuffer)
  })
}

export async function deleteAudio(publicId: string) {
  try {
    await cloudinary.uploader.destroy(publicId, { resource_type: 'video' })
  } catch (e) {
    console.error('Cloudinary delete error:', e)
  }
}

export function getSignedUploadParams(projectId: string, userId: string) {
  const timestamp = Math.round(Date.now() / 1000)
  const folder = `recordings/${userId}/${projectId}`

  // Only sign folder + timestamp — do NOT include format
  const signature = cloudinary.utils.api_sign_request(
    { timestamp, folder },
    process.env.CLOUDINARY_API_SECRET!
  )

  return {
    timestamp,
    signature,
    folder,
    cloud_name: process.env.CLOUDINARY_CLOUD_NAME,
    api_key: process.env.CLOUDINARY_API_KEY,
  }
}