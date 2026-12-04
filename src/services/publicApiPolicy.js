// La dirección fija se autoriza en el código publicado; demo-api.json solo anuncia la conexión activa.
export function publicApiDestination(value, policy = {}) {
  if (typeof value !== 'string' || value !== value.trim() || /[\s\\?#]/.test(value)) return null
  let url
  try { url = new URL(value) } catch { return null }
  if (url.protocol !== 'https:' || url.port || url.username || url.password || url.pathname !== '/api') return null
  const temporary = /^[a-z0-9-]+\.trycloudflare\.com$/.test(url.hostname)
  const fixed = ['ngrok', 'externo'].includes(policy.proveedor) && policy.origen === url.origin
  const temporaryMode = policy.proveedor == null && policy.origen == null
  if (!(temporaryMode && temporary) && !fixed) return null
  if (fixed && policy.proveedor === 'ngrok' && !/^[a-z0-9-]+\.ngrok-free\.(?:app|dev)$/.test(url.hostname)) return null
  return { api: url.href, remoto: true, ngrok: Boolean(fixed && policy.proveedor === 'ngrok') }
}
