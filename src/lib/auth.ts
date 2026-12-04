import bcrypt from 'bcryptjs'
import crypto from 'crypto'

const SESSION_KEY = 'sas_session'
const SESSION_SECRET = process.env.SESSION_SECRET || 'sas-default-secret-change-in-production'
const SESSION_MAX_AGE = 8 * 60 * 60

export type SessionUser =
  | { role: 'admin'; id: string; username: string; name: string }
  | { role: 'student'; id: string; studentId: string; name: string }

export function hashPassword(p: string) {
  return bcrypt.hashSync(p, 12)
}

export function verifyPassword(p: string, hash: string) {
  return bcrypt.compareSync(p, hash)
}

export function createSession(user: SessionUser): string {
  const payload = JSON.stringify({ ...user, exp: Date.now() + SESSION_MAX_AGE * 1000 })
  const encoded = Buffer.from(payload).toString('base64url')
  const sig = crypto.createHmac('sha256', SESSION_SECRET).update(encoded).digest('base64url')
  return `${encoded}.${sig}`
}

export function getSession(token?: string): SessionUser | null {
  if (!token) return null
  const parts = token.split('.')
  if (parts.length !== 2) return null
  const [encoded, sig] = parts
  const expectedSig = crypto.createHmac('sha256', SESSION_SECRET).update(encoded).digest('base64url')
  if (sig !== expectedSig) return null
  try {
    const payload = JSON.parse(Buffer.from(encoded, 'base64url').toString())
    if (payload.exp && Date.now() > payload.exp) return null
    delete payload.exp
    return payload as SessionUser
  } catch {
    return null
  }
}

export function destroySession(_token: string) {}
export function countActiveSessions(): number { return 0 }

export const SESSION_COOKIE = SESSION_KEY
export const SECURE_COOKIE_OPTIONS = {
  httpOnly: true,
  sameSite: 'lax' as const,
  secure: process.env.NODE_ENV === 'production',
  path: '/',
  maxAge: SESSION_MAX_AGE,
}
