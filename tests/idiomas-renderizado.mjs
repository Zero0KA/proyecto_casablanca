// Prueba de renderizado sin HTTP ni PostgreSQL. El idioma y la sesión son fixtures de QA.
import {createServer} from 'vite'
import {createElement as h} from 'react'
import {renderToStaticMarkup} from 'react-dom/server'
import {MemoryRouter,Route,Routes} from 'react-router-dom'
import fs from 'node:fs'
import path from 'node:path'
import {fileURLToPath} from 'node:url'
import assert from 'node:assert/strict'
const root=path.dirname(path.dirname(fileURLToPath(import.meta.url)))
const results=[]
for(const language of ['es','en']){
 const server=await createServer({root,configFile:path.join(root,'vite.config.js'),mode:'test',server:{middlewareMode:true,hmr:false,watch:null},plugins:[{name:'qa-fixed-language',enforce:'pre',resolveId(source,importer){if(importer?.includes('/src/')&&/\/useLanguage(?:\.js)?$/.test(source))return '\0qa-language'},load(id){if(id==='\0qa-language')return `export function useLanguage(){return [${JSON.stringify(language)},()=>{}]}`}}]})
 try{
  const {SessionContext}=await server.ssrLoadModule('/src/components/SessionContext.js')
  const context={usuario:{usuario_id:'33333333-3333-4333-8333-333333333333',nombre:'QA',email:'qa@example.invalid',administrador:true},cargando:false,error:'',salir:async()=>{},refrescar:async()=>{}}
  async function render(module,props={},route='/admin/atractivos',pattern=route){
   const {default:Component}=await server.ssrLoadModule(module)
   return renderToStaticMarkup(h(SessionContext.Provider,{value:context},h(MemoryRouter,{initialEntries:[route]},h(Routes,null,h(Route,{path:pattern,element:h(Component,props)})))))
  }
  function check(name,html,expected){for(const text of expected)assert.ok(html.includes(text),`${language}: ${name}: falta ${text}`);results.push({idioma:language,caso:name,correcto:true})}
  check('Navegación administrativa',await render('/src/components/AdminNav.jsx'),language==='en'?['Attractions','Routes and stops','Categories','Schedule','Nearby services','Accounts']:['Atractivos','Rutas y paradas','Categorías','Agenda','Servicios cercanos','Cuentas'])
  check('Categorías e iconos',await render('/src/pages/Categories.jsx'),language==='en'?['Manage categories','Category name','Museum','Photography','Preview']:['Administrar categorías','Nombre de la categoría','Museo','Fotografía','Vista previa'])
  check('Administración de atractivos',await render('/src/pages/AdminContent.jsx',{kind:'atractivo'}),language==='en'?['Manage attractions','Create attraction','Add initial catalogue']:['Administrar atractivos','Crear atractivo','Agregar catálogo inicial'])
  check('Administración de rutas',await render('/src/pages/AdminContent.jsx',{kind:'ruta'}),language==='en'?['Manage routes','Create route']:['Administrar rutas','Crear ruta'])
  const id='11111111-1111-4111-8111-111111111111'
  check('Administración de paradas',await render('/src/pages/AdminContent.jsx',{kind:'parada'},`/admin/rutas/${id}/paradas`,'/admin/rutas/:id/paradas'),language==='en'?['Stops on','Create stop','Back to routes']:['Paradas de','Crear parada','Volver a rutas'])
  const form={traducciones:{es:{nombre:'Nombre propio',descripcion:'Texto propio',imagen_texto_alternativo:''},en:{nombre:'Custom name',descripcion:'Custom text',imagen_texto_alternativo:''}},imagen_principal:'',latitud:'',longitud:'',categoria_ids:[],orden:1}
  const fields=await render('/src/components/ContentFields.jsx',{form,setForm:()=>{},kind:'parada',categories:[],attractions:[]})
  check('Campos bilingües y coordenadas',fields,language==='en'?['Name (','Description (','Associated attraction','Position in the route','Latitude','Location precision']:['Nombre (','Descripción (','Atractivo asociado','Posición en la ruta','Latitud','Precisión de la ubicación'])
  assert.ok(fields.includes('value="Nombre propio"'));assert.ok(fields.includes('value="Custom name"'))
  const visit={tema:'general',direccion:'',web_url:'',textos:{es:{historia:'',visita:'',horario:'',narracion:'',audio_url:''},en:{historia:'',visita:'',horario:'',narracion:'',audio_url:''}},guia:[],fuentes:[],aviso:{es:{texto:''},en:{texto:''}},cierre_desde:null,cierre_hasta:null,tipo_aviso:'informacion'}
  check('Información práctica y cierres',await render('/src/components/VisitFields.jsx',{value:visit,onChange:()=>{}}),language==='en'?['Visitor information','Notices and temporary closures','Published opening times','Narration text','Add theme']:['Información de visita','Avisos y cierres temporales','Horario informado','Relato para escuchar','Añadir tema'])
  check('Administración de agenda',await render('/src/pages/AdminExperience.jsx',{kind:'eventos'}),language==='en'?['Schedule','Create event','Confirmed activities']:['Agenda','Crear evento','Actividades confirmadas'])
  check('Administración de servicios',await render('/src/pages/AdminExperience.jsx',{kind:'servicios'}),language==='en'?['Nearby services','Create service']:['Servicios cercanos','Crear servicio'])
  check('Administración de cuentas',await render('/src/pages/Users.jsx'),language==='en'?['Account management','Search by email','Loading accounts']:['Administración de cuentas','Buscar por correo','Cargando cuentas'])
  check('Perfil',await render('/src/pages/Profile.jsx'),language==='en'?['Administrator account','My journeys','Previous','Next']:['Cuenta administradora','Mis recorridos','Anterior','Siguiente'])
  check('Inicio de sesión',await render('/src/pages/Login.jsx'),language==='en'?['Welcome to Casablanca','Sign in','Email','Password','Create an account']:['Bienvenido a Casablanca','Iniciar sesión','Correo','Contraseña','Crear una cuenta'])
  const {historicRoute}=await server.ssrLoadModule('/src/data/historicRoute.js')
  check('Mapa ilustrado y ayudas',await render('/src/components/HistoricMap.jsx',{route:historicRoute,selectedKey:historicRoute.stops[0].key,onSelect:()=>{}}),language==='en'?['Show route','Route stops','Previous','Next','Illustrated map','casco-historico.en.svg']:['Mostrar trazado','Paradas del recorrido','Anterior','Siguiente','Mapa ilustrado','casco-historico.svg'])
  check('Confirmación de acciones',await render('/src/components/ConfirmationProvider.jsx'),language==='en'?['Confirm action','Cancel','Confirm']:['Confirmar operación','Cancelar','Confirmar'])
 }finally{await server.close()}
}
console.log(JSON.stringify({metodo:'renderizado SSR con fixtures de idioma y sesión, sin API ni PostgreSQL',correctos:results.length,fallos:0,casos:results},null,2))
