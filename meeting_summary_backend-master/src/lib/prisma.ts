import { PrismaClient } from '@prisma/client'
import path from 'path'

declare global {
  var prisma: PrismaClient | undefined
}

const dbPath = path.join(process.cwd(), 'prisma', 'dev.db')

export const prisma =
  global.prisma ||
  new PrismaClient({
    datasourceUrl: `file:${dbPath}`,
    log: ['error', 'warn'],
  })

if (process.env.NODE_ENV !== 'production') global.prisma = prisma