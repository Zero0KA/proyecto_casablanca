import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'node:fs'
import path from 'node:path'
import {fileURLToPath} from 'node:url'
import {Linter} from 'eslint'
import {createElement} from 'react'
import {renderToStaticMarkup} from 'react-dom/server'
import {uiEnglish} from '../src/i18n/ui.en.js'
import {messageEnglish,translateMessage} from '../src/i18n/messages.js'
import {translate,countryName,formatDate,validationText} from '../src/i18n/translate.js'
import {newContent,contentPayload} from '../src/data/contentForm.js'

const root=path.dirname(path.dirname(fileURLToPath(import.meta.url)))
const list=dir=>fs.readdirSync(dir,{withFileTypes:true}).flatMap(e=>e.isDirectory()?list(path.join(dir,e.name)):e.name.endsWith('.jsx')?[path.join(dir,e.name)]:[])
const known=key=>Object.hasOwn(uiEnglish,key.trim())||Object.values(uiEnglish).includes(key.trim())||['C','m','Casablanca','CHACABUCO','Español','English','https://'].includes(key.trim())
const words=text=>/[A-Za-zÁÉÍÓÚÑáéíóúñ]/.test(text)

test('Navegación, administración y estados cambian de idioma sin cambiar códigos',()=>{
 assert.equal(translate('Iniciar sesión','en'),'Sign in')
 assert.equal(translate('Rutas y paradas','en'),'Routes and stops')
 assert.equal(translate('bloqueado','en'),'blocked')
 assert.equal(translate('en_curso','es'),'en_curso')
 assert.equal(translate(' Guardar ','en'),' Save ')
 assert.equal(translate('Casablanca','en'),'Casablanca')
})
test('El diccionario conserva todos los parámetros de las frases',()=>{
 for(const [es,en]of Object.entries(uiEnglish)){
  assert.ok(en.trim(),es)
  assert.deepEqual([...es.matchAll(/\{\w+\}/g)].map(x=>x[0]).sort(),[...en.matchAll(/\{\w+\}/g)].map(x=>x[0]).sort(),es)
 }
})
test('Los nombres interpolados se conservan como texto y React los escapa',()=>{
 const name='<img src=x onerror=alert(1)>'
 const message=translate('¿Eliminar {name}?','en',{name})
 assert.equal(message,'Delete '+name+'?')
 assert.match(renderToStaticMarkup(createElement('p',null,message)),/&lt;img/)
 assert.doesNotMatch(renderToStaticMarkup(createElement('p',null,message)),/<img/)
})
test('Los mensajes de negocio conservan la causa en inglés',()=>{
 assert.match(translateMessage('Hay paradas sin imagen. Cada parada necesita una imagen para publicar la ruta.','en'),/Each stop needs an image/)
 assert.match(translateMessage('La edad debe ser un entero entre 18 y 90.','en'),/18 and 90/)
 assert.match(translateMessage('Falta completar nombre (en) o supera la longitud permitida.','en'),/name \(en\)/)
 assert.match(translateMessage('El campo lugar no es válido.','en'),/venue/)
 assert.match(translateMessage('Revisa el nombre (es).','en'),/name \(es\)/)
 assert.equal(translateMessage('Detalle privado desconocido','en'),'The operation could not be completed. Please try again.')
})
test('Los errores ya guardados pueden mostrarse con cualquiera de los idiomas',()=>{
 const source='Ya existe una cuenta con ese correo.'
 assert.equal(translateMessage(source,'es'),source)
 assert.equal(translateMessage(source,'en'),'An account with that email already exists.')
 assert.equal(translateMessage('','en'),'')
})
test('Todos los textos literales y etiquetas de la interfaz están cubiertos',()=>{
 const errors=[]
 const attributes=new Set(['aria-label','aria-description','aria-valuetext','title','placeholder','alt'])
 for(const file of list(path.join(root,'src'))){
  const linter=new Linter()
  const messages=linter.verify(fs.readFileSync(file,'utf8'),[{
   files:['**/*.jsx'],languageOptions:{ecmaVersion:'latest',sourceType:'module',parserOptions:{ecmaFeatures:{jsx:true}}},
   plugins:{translation:{rules:{coverage:{create(context){
    const report=(node,message)=>context.report({node,message})
    return{
     JSXText(node){const text=node.value.trim();const autonym=node.parent?.openingElement?.name?.name==='option'&&['Español','English'].includes(text);if(words(text)&&!autonym&&!['Casablanca','CHACABUCO'].includes(text))report(node,'Texto sin localización: '+text)},
     JSXAttribute(node){if(attributes.has(node.name.name)&&node.value?.type==='Literal'&&words(node.value.value)&&!['https://'].includes(node.value.value))report(node,'Etiqueta sin localización: '+node.value.value)},
     CallExpression(node){if(node.callee.name==='t'&&node.arguments[0]?.type==='Literal'&&typeof node.arguments[0].value==='string'&&!known(node.arguments[0].value))report(node,'Traducción ausente: '+node.arguments[0].value)},
     JSXExpressionContainer(node){if(node.expression.type==='Identifier'&&['error','notice','mensaje','label','l'].includes(node.expression.name))report(node,'Texto dinámico sin localización: '+node.expression.name)},
    }
   }}}}},rules:{'translation/coverage':'error'},
  }],{filename:path.relative(root,file)})
  errors.push(...messages.map(m=>`${path.relative(root,file)}:${m.line}: ${m.message}`))
 }
 assert.deepEqual(errors,[])
})
test('Todos los mensajes literales públicos de la API tienen traducción',()=>{
 const errors=[]
 for(const name of ['catalogo','sesiones','registro','experiencias','contenidos','categorias','turismo','server']){
  const linter=new Linter(),file='backend/'+name+'.cjs'
  const messages=linter.verify(fs.readFileSync(path.join(root,file),'utf8'),[{
   languageOptions:{ecmaVersion:'latest',sourceType:'commonjs'},plugins:{translation:{rules:{messages:{create(context){return{
    Property(node){if((node.key.name||node.key.value)!=='mensaje')return
     const visit=n=>{if(!n||typeof n!=='object')return;if(n.type==='ConditionalExpression'){visit(n.consequent);visit(n.alternate);return}if(n.type==='Literal'&&typeof n.value==='string'&&words(n.value)&&!Object.hasOwn(messageEnglish,n.value)&&!Object.hasOwn(uiEnglish,n.value))context.report({node:n,message:'Mensaje público sin traducción: '+n.value});for(const [k,v]of Object.entries(n)){if(['parent','range','loc'].includes(k))continue;if(Array.isArray(v))v.forEach(visit);else if(v&&typeof v==='object')visit(v)}}
     visit(node.value)
    },
   }}}}}},rules:{'translation/messages':'error'},
  }],{filename:file})
  errors.push(...messages.map(m=>`${file}:${m.line}: ${m.message}`))
 }
 assert.deepEqual(errors,[])
})
test('Las validaciones de formularios usan el idioma de la página',()=>{
 assert.equal(validationText({tagName:'INPUT',validity:{valueMissing:true}},'en'),'Please fill in this field.')
 assert.equal(validationText({tagName:'SELECT',validity:{valueMissing:true}},'es'),'Selecciona una opción.')
 assert.equal(validationText({type:'email',validity:{typeMismatch:true}},'en'),'Please enter a valid email address.')
 assert.equal(validationText({min:'18',validity:{rangeUnderflow:true}},'en'),'The minimum value is 18.')
 assert.equal(validationText({max:'90',validity:{rangeOverflow:true}},'es'),'El valor máximo es 90.')
})
test('Países y fechas se localizan conservando los valores originales',()=>{
 assert.equal(countryName('DE','en'),'Germany');assert.equal(countryName('DE','es'),'Alemania')
 const value='2026-12-11T15:30:00Z';assert.notEqual(formatDate(value,'en'),formatDate(value,'es'));assert.equal(value,'2026-12-11T15:30:00Z')
 assert.equal(formatDate('invalid','en'),'—')
})
test('Los datos editados no se traducen ni se alteran por la interfaz',()=>{
 const form=newContent('parada');form.traducciones.es={nombre:'Parada personal',descripcion:'Texto propio',imagen_texto_alternativo:''};form.traducciones.en={nombre:'Personal stop',descripcion:'Own text',imagen_texto_alternativo:''};form.latitud='-33.32';form.longitud='-71.41';form.orden=2
 const before=structuredClone(form);const first=contentPayload(form,'parada');translate('Guardar','en');const second=contentPayload(form,'parada')
 assert.deepEqual(first,second);assert.deepEqual(form,before);assert.equal(second.orden,2);assert.equal(second.latitud,-33.32)
})
test('La preferencia se conserva y sigue funcionando si guardar en localStorage falla',async()=>{
 const original=globalThis.window,store=new Map(),target=new EventTarget()
 globalThis.window={localStorage:{getItem:key=>store.get(key)??null,setItem:(key,value)=>store.set(key,value)},addEventListener:target.addEventListener.bind(target),removeEventListener:target.removeEventListener.bind(target),dispatchEvent:target.dispatchEvent.bind(target)}
 try{
  const language=await import('../src/i18n/language.js?test=storage')
  assert.equal(language.getLanguage(),'es');language.setLanguage('en');assert.equal(language.getLanguage(),'en');assert.equal(store.get(language.LANGUAGE_KEY),'en')
  let calls=0;const unsubscribe=language.subscribeLanguage(()=>calls++);language.setLanguage('es');assert.equal(calls,1)
  globalThis.window.localStorage.setItem=()=>{throw Error('blocked')};language.setLanguage('en');assert.equal(language.getLanguage(),'en');assert.equal(calls,2)
  unsubscribe();language.setLanguage('es');assert.equal(calls,2)
 }finally{if(original===undefined)delete globalThis.window;else globalThis.window=original}
})
test('Cambiar el idioma desde otra pestaña actualiza la preferencia compartida',async()=>{
 const original=globalThis.window,store=new Map(),target=new EventTarget()
 globalThis.window={localStorage:{getItem:key=>store.get(key)??null,setItem:(key,value)=>store.set(key,value)},addEventListener:target.addEventListener.bind(target),removeEventListener:target.removeEventListener.bind(target),dispatchEvent:target.dispatchEvent.bind(target)}
 try{
  const language=await import('../src/i18n/language.js?test=tabs');let calls=0;const off=language.subscribeLanguage(()=>calls++)
  store.set(language.LANGUAGE_KEY,'en');const event=new Event('storage');Object.assign(event,{key:language.LANGUAGE_KEY,newValue:'en'});target.dispatchEvent(event)
  assert.equal(language.getLanguage(),'en');assert.equal(calls,1);off()
 }finally{if(original===undefined)delete globalThis.window;else globalThis.window=original}
})
test('El mapa inglés conserva la geometría, las calles y los puntos del original',()=>{
 const clean=s=>s.replace(/<(title|desc)>[\s\S]*?<\/\1>/g,'').replace(/<text\b[^>]*>[\s\S]*?<\/text>/g,'')
 const es=fs.readFileSync(path.join(root,'public/maps/casco-historico.svg'),'utf8'),en=fs.readFileSync(path.join(root,'public/maps/casco-historico.en.svg'),'utf8')
 assert.equal(clean(es),clean(en));assert.match(en,/>FIRE STATION</);assert.match(en,/>CHACABUCO</)
})
test('El lanzador mantiene las dos comprobaciones de versión compatibles con la API',()=>{
 const server=fs.readFileSync(path.join(root,'backend/server.cjs'),'utf8'),launcher=fs.readFileSync(path.join(root,'iniciar-demo.ps1'),'utf8')
 const version=/version: '([^']+)'/.exec(server)[1];assert.equal((launcher.match(new RegExp("version -ne '"+version+"'",'g'))||[]).length,2)
})
