import { useEffect, useRef, useState } from 'react'

export default function Narration({ text, language = 'es', audioUrl = '', identity = '', showSafety = false }) {
  const [playing,setPlaying] = useState(false), [paused,setPaused] = useState(false), [error,setError] = useState('')
  const utterance = useRef(null), audio = useRef(null)
  const available = typeof window !== 'undefined' && 'speechSynthesis' in window
  useEffect(() => {
    const element=audio.current
    return () => { if (utterance.current && available) window.speechSynthesis.cancel(); element?.pause() }
  },[text,language,identity,available])
  function stop() { if (available) window.speechSynthesis.cancel(); audio.current?.pause(); utterance.current=null; setPlaying(false); setPaused(false) }
  function play() {
    setError('')
    if (!available) { setError(language === 'en' ? 'Audio is unavailable on this browser. The text remains available.' : 'La narración no está disponible en este navegador. El texto sigue disponible.'); return }
    if (playing && !paused) { window.speechSynthesis.pause(); setPaused(true); return }
    if (paused) { window.speechSynthesis.resume(); setPaused(false); return }
    document.querySelectorAll('audio').forEach(element=>element.pause())
    window.speechSynthesis.cancel()
    const sentence = new SpeechSynthesisUtterance(text)
    sentence.lang=language === 'en' ? 'en-US' : 'es-CL'; sentence.rate=.93
    const voice=window.speechSynthesis.getVoices().find(v=>v.lang.toLowerCase().startsWith(language))
    if (voice) sentence.voice=voice
    sentence.onend=() => { setPlaying(false); setPaused(false); utterance.current=null }
    sentence.onerror=e => { setPlaying(false); setPaused(false); if (!['canceled','interrupted'].includes(e.error)) setError(language === 'en' ? 'Audio could not be played. The text remains available.' : 'No se pudo reproducir la narración. El texto sigue disponible.') }
    utterance.current=sentence;setPlaying(true);setPaused(false);window.speechSynthesis.speak(sentence)
  }
  if (!text?.trim() && !audioUrl) return null
  return <div className="narration-control" key={`${identity}:${language}`}>
    {audioUrl ? <audio onPlay={()=>{if(available)window.speechSynthesis.cancel();document.querySelectorAll('audio').forEach(element=>{if(element!==audio.current)element.pause()})}} ref={audio} controls preload="none" src={audioUrl} onError={() => setError('No se pudo cargar el audio. El texto sigue disponible.')} /> : <div className="narration-buttons"><button type="button" className="btn btn-outline" onClick={play} aria-label={language === 'en' ? 'Listen to this content' : 'Escuchar este contenido'}>{playing && !paused ? (language === 'en' ? 'Pause' : 'Pausar') : paused ? (language === 'en' ? 'Continue' : 'Continuar') : (language === 'en' ? 'Listen' : 'Escuchar')}</button>{playing && <button type="button" className="btn btn-text" onClick={stop}>{language === 'en' ? 'Stop' : 'Detener'}</button>}</div>}
    {error && <p role="status" className="audio-error">{error}</p>}
    {showSafety && <small>{language === 'en' ? 'Listening is recommended during a safe stop, with a volume that allows awareness of traffic.' : 'La escucha se recomienda durante una pausa segura, con un volumen que permita percibir el tránsito.'}</small>}
  </div>
}
