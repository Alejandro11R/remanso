/* Remanso — la portada. La niebla la abre y la cierra el CSS; aquí solo van la hora y lo que se mueve al bajar. */
(() => {
  'use strict';

  const lang = document.documentElement.lang === 'en' ? 'en' : 'es';
  const DIAS = {
    es: ['domingo', 'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado'],
    en: ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday']
  };
  const MESES = {
    es: ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'],
    en: ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December']
  };

  // Como la pantalla de bloqueo: `date +%-I:%M` y lockscreen-info.sh date
  const hora = d => `${d.getHours() % 12 || 12}:${String(d.getMinutes()).padStart(2, '0')}`;
  const fecha = (d, l = lang) => l === 'en'
    ? `${DIAS.en[d.getDay()]}, ${MESES.en[d.getMonth()]} ${d.getDate()}`
    : `${DIAS.es[d.getDay()]}, ${d.getDate()} de ${MESES.es[d.getMonth()]}`;

  const llegada = document.getElementById('llegada');
  window.Portada = { hora, fecha, mundo: llegada ? llegada.dataset.mundo : '' };

  try { sessionStorage.setItem('niebla-vista', '1'); } catch (_) { /* sin almacenamiento la niebla se abre cada vez */ }

  // ------------------------------------------------------------ La hora, alineada al minuto
  const elHora = document.querySelector('.llegada__hora .hora');
  const elFecha = document.querySelector('.llegada__hora .fecha');
  function ponHora() {
    const d = new Date();
    if (elHora) { elHora.textContent = hora(d); elHora.dateTime = d.toISOString(); }
    if (elFecha) elFecha.textContent = fecha(d);
    setTimeout(ponHora, 60000 - (d.getSeconds() * 1000 + d.getMilliseconds()) + 50);
  }
  ponHora();
})();
