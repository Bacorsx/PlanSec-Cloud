/* Capturas automáticas: el gestor importa la salida real de los comandos de evidencia (JSON de comun/capturas.sh en
   web-NN y bd-NN, y de aws/capturas-aws.sh en CloudShell), la dibuja como imagen de terminal y la deja en la fila de
   la bitácora o en la prueba que corresponde. El PDF las incluye igual que una captura subida a mano.
   Cada imagen dice que fue generada desde la salida del comando, con host, fecha UTC y sha256 de esa salida.
   El texto de cada salida queda en datos._capturas[clave][host] para volver a dibujar la imagen cuando llega otro host.
   Nunca cambia el «Resultado» de una prueba: eso lo decide la persona que revisa la evidencia. */
const CAP_AREA = [[/^T0[46] /, 'Red / VPC'], [/^T05 /, 'Security Groups'], [/^T08 /, 'Base de datos'], [/IA-2/, 'MFA'],
  [/^T09 \/ SC-7/, 'Firewall host'], [/^T09 /, 'Hardening SO'], [/^T10 |^HZ-/, 'Auditoría'], [/SC-28/, 'Cifrado LUKS'], [/CP-9|CP-10/, 'Respaldo']];
const CAP_MAX_LINEAS = 58, CAP_COLS = 132;

function capClave(it) { return it.destino === 'prueba' ? 'prueba:' + it.id : 'bitacora:' + it.ref; }

function capDibujar(titulo, paneles) {   // paneles: [{host, generado, comando, salida, sha256}]
  const W = 1400, LH = 19, PAD = 18, F = '15px Consolas, "Cascadia Mono", "DejaVu Sans Mono", monospace';
  const cortar = (l) => { l = l.replace(/\t/g, '    '); const r = []; for (let i = 0; i < l.length; i += CAP_COLS) r.push(l.slice(i, i + CAP_COLS)); return r.length ? r : ['']; };
  const bloques = paneles.map((p) => {
    let ls = String(p.salida || '').split('\n').flatMap(cortar);
    const extra = ls.length - CAP_MAX_LINEAS;
    if (extra > 0) ls = ls.slice(0, CAP_MAX_LINEAS).concat([`… (${extra} líneas más en la salida original)`]);
    return { p, ls };
  });
  const H = 46 + bloques.reduce((a, b) => a + 2 * LH + 12 + b.ls.length * LH + PAD, 0) + 34;
  const c = document.createElement('canvas'); c.width = W; c.height = H; const g = c.getContext('2d');
  g.fillStyle = '#0d1117'; g.fillRect(0, 0, W, H);
  g.fillStyle = `rgb(${CFG.rgb.join(',')})`; g.fillRect(0, 0, W, 40);
  g.fillStyle = '#ffffff'; g.font = 'bold 18px Segoe UI, Arial, sans-serif'; g.textBaseline = 'middle'; g.fillText(titulo, PAD, 20);
  let y = 46; g.textBaseline = 'top';
  bloques.forEach(({ p, ls }) => {
    g.fillStyle = '#161b22'; g.fillRect(PAD / 2, y, W - PAD, 2 * LH + 6);
    g.font = 'bold ' + F; g.fillStyle = '#7ee787'; g.fillText(`[${p.host}]  ${p.generado.replace('T', ' ').replace('Z', ' UTC')}`, PAD, y + 3);
    g.font = F; g.fillStyle = '#79c0ff'; g.fillText('$ ' + p.comando.slice(0, CAP_COLS - 2), PAD, y + LH + 3);
    y += 2 * LH + 12; g.fillStyle = '#e6edf3';
    ls.forEach((l) => { g.fillText(l, PAD, y); y += LH; });
    y += PAD;
  });
  g.fillStyle = '#8b949e'; g.font = '13px Segoe UI, Arial, sans-serif';
  g.fillText(`Imagen generada automáticamente por el gestor PlanSec-${CFG.nn} desde la salida real del comando · sha256 ${paneles.map((p) => p.host + ' ' + String(p.sha256).slice(0, 12)).join(' · ')} · importada ${new Date().toISOString().slice(0, 16).replace('T', ' ')} UTC`, PAD, H - 26);
  return c.toDataURL('image/jpeg', 0.82);
}

function capResumenPrueba(id, paneles) {
  const sal = paneles.map((p) => p.salida).join('\n');
  const cod = [...sal.matchAll(/código salida: (\d+)/g)].map((m) => +m[1]);
  if (id === 'P4') return cod.length && cod.every((n) => n !== 0)
    ? `Sin salida a Internet desde ${paneles.map((p) => p.host).join(', ')}: ping y curl fallan (código ${cod.join(', ')}).`
    : `ATENCIÓN: ${paneles.map((p) => p.host).join(', ')} todavía tiene salida a Internet (curl respondió): la NAT sigue activa y P4 aún no se cumple.`;
  if (id === 'P5') {
    const ok = /Permission denied/.test(sal) && /passwordauthentication no/i.test(sal);
    const root = (sal.match(/permitrootlogin (\S+)/i) || [])[1] || '?';
    return ok ? `SSH como root o con contraseña rechazado en ${paneles.map((p) => p.host).join(', ')}: «Permission denied (publickey)»; passwordauthentication no; permitrootlogin ${root}.`
      : `Revisar: el intento de SSH con contraseña no fue rechazado como se esperaba en ${paneles.map((p) => p.host).join(', ')}.`;
  }
  return `Ver captura automática (${paneles.map((p) => p.host + ' ' + p.generado).join('; ')}).`;
}

async function importarCapturas(files) {
  const paquetes = [];
  for (const f of files) {
    try { const d = JSON.parse(await f.text()); if (d && d.tipo === 'capturas-plansec' && Array.isArray(d.items)) paquetes.push(d); else throw 0; }
    catch (e) { alert(`«${f.name}» no es un archivo de capturas (capturas.sh o capturas-aws.sh).`); return; }
  }
  const nn = String((datos.meta || {}).nn || CFG.nn);
  const ajenos = paquetes.filter((d) => String(d.nn) !== nn);
  if (ajenos.length && !confirm(`${ajenos.map((d) => d.host).join(', ')} es del despliegue ${ajenos[0].nn} y este proyecto es el ${nn}. ¿Importar igual?`)) return;
  const almacen = asegurar('_capturas', {}); const tocadas = new Map(); const omitidas = [];
  paquetes.forEach((d) => d.items.forEach((it) => {
    const k = capClave(it);
    if (!it.listo) { omitidas.push(`${d.host}: ${it.titulo} (paso aún no aplicado)`); return; }
    const paneles = Object.assign({}, almacen[k] ? almacen[k].paneles : {});
    paneles[d.host] = { host: d.host, generado: d.generado, comando: it.comando, salida: it.salida, sha256: it.sha256 };
    almacen[k] = { titulo: it.titulo, destino: it.destino, ref: it.ref, id: it.id, comando: it.comando, paneles };
    tocadas.set(k, almacen[k]);
  }));
  if (!tocadas.size) { alert('Ninguna captura lista para importar.\n\n' + omitidas.join('\n')); return; }
  const lista = [...tocadas.values()].map((c) => `• ${c.destino === 'prueba' ? 'Prueba ' + c.id : 'Bitácora ' + c.ref} — ${c.titulo} [${Object.keys(c.paneles).join(' + ')}]`);
  if (!confirm(`Se generarán ${tocadas.size} captura(s):\n${lista.join('\n')}${omitidas.length ? `\n\nOmitidas (${omitidas.length}):\n${omitidas.join('\n')}` : ''}\n\nNo se cambia el «Resultado» de ninguna prueba. ¿Continuar?`)) return;
  let nuevas = 0;
  tocadas.forEach((c, k) => {
    const paneles = Object.values(c.paneles).sort((a, b) => a.host.localeCompare(b.host));
    const img = capDibujar(c.titulo, paneles);
    const desc = `Captura automática: salida de «${c.comando}» en ${paneles.map((p) => `${p.host} (${p.generado}, sha256 ${String(p.sha256).slice(0, 12)})`).join(' y ')}.`;
    if (c.destino === 'prueba') {
      const t = (datos.pruebas || []).find((x) => x.id === c.id); if (!t) return;
      if (!t.imagen || t._auto) { t.imagen = img; t._auto = k; }
      if (!String(t.obtenido || '').trim() || t._autoObt) { t.obtenido = capResumenPrueba(c.id, paneles); t._autoObt = true; }
      return;
    }
    const bit = asegurar('bitacora', []);
    let f = bit.find((x) => x._auto === k) || bit.find((x) => norm(x.ref) === norm(c.ref) && !x.imagen && !x._auto);
    if (!f) { f = { fecha: '', area: (CAP_AREA.find(([re]) => re.test(c.ref)) || [0, 'Instancias'])[1], configuracion: c.titulo, comando: '', responsable: '', ref: c.ref, evidencia: c.titulo, descripcion: '' }; bit.push(f); nuevas++; }
    f.imagen = img; f._auto = k; f.fecha = paneles[paneles.length - 1].generado.slice(0, 10);
    if (!String(f.comando || '').trim() || f._autoCmd) { f.comando = c.comando; f._autoCmd = true; }
    if (!String(f.descripcion || '').trim() || f._autoDesc) { f.descripcion = desc; f._autoDesc = true; }
  });
  guardar(); render(); aviso(`${tocadas.size} captura(s) automática(s) generadas${nuevas ? `, ${nuevas} fila(s) nuevas en la bitácora` : ''}`);
}

function renderCapturas() {
  const alm = datos._capturas || {}; const n = Object.keys(alm).length;
  const hosts = [...new Set(Object.values(alm).flatMap((c) => Object.values(c.paneles).map((p) => `${p.host} ${p.generado.slice(0, 16).replace('T', ' ')}`)))];
  return `<div class="tarjeta"><h2>Capturas automáticas</h2>
    <p class="ayuda">El gestor genera las capturas desde la salida real de los comandos de evidencia y las pone en la fila de la bitácora o en la prueba que corresponde (el PDF las incluye). Desde tu PC, en PowerShell:</p>
    <pre class="cmd">ssh bd-${esc(CFG.nn)}  "sudo bash ~/plansec-${esc(CFG.nn)}/app-aws/instalador/comun/capturas.sh" &gt; capturas-bd-${esc(CFG.nn)}.json
ssh web-${esc(CFG.nn)} "sudo bash ~/plansec-${esc(CFG.nn)}/app-aws/instalador/comun/capturas.sh" &gt; capturas-web-${esc(CFG.nn)}.json</pre>
    <p class="ayuda">En CloudShell: <code>bash capturas-aws.sh &gt; capturas-aws.json</code> → Acciones → Descargar archivo. Vuelve a importar después de cada fase: la imagen de cada fila se actualiza y las de otro servidor se conservan. No cambia el «Resultado» de las pruebas.</p>
    <div class="fila-botones"><button class="btn primario" data-accion="capturas">Importar capturas automáticas</button></div>
    ${n ? `<p class="ayuda">${n} captura(s) automática(s). Última salida por servidor: ${hosts.map(esc).join(' · ')}</p>` : ''}</div>`;
}
