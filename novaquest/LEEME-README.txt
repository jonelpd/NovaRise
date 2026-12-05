Planeta Nova: Mates y Código · Math & Code — v4
Un juego de NovaRise Games · A NovaRise Games title

=== ESPAÑOL ===

CONTENIDO DEL KIT
- index.html .............. El juego completo (español e inglés).
- manifest.webmanifest .... Permite instalar el juego como app en móvil, tablet u ordenador.
- sw.js ................... Service worker: el juego funciona sin conexión después de la primera visita.
- icon-192.png, icon-512.png  Iconos de la app.

CÓMO PUBLICARLO
1. Sube los 5 archivos a la misma carpeta de vuestro servidor, por ejemplo: https://novarisegames.com/novaquest/
2. Tiene que servirse por HTTPS. Si no, el modo sin conexión y la instalación no funcionan; el juego sí.
3. Enlace directo en inglés: index.html?lang=en · En español: index.html?lang=es

INSERTARLO EN OTRA PÁGINA O PORTAL
<iframe src="https://novarisegames.com/novaquest/index.html" width="100%" height="900"
        style="border:0;max-width:1200px" allow="fullscreen" title="Planeta Nova"></iframe>
(Dentro de un iframe el juego funciona igual; la instalación como app solo se ofrece al abrirlo directamente.)

PRIVACIDAD
- No hay registro, ni anuncios, ni envío de datos a ningún servidor.
- El progreso se guarda en el navegador del niño (localStorage).
- Para pasar el progreso a otro dispositivo: Familias y docentes > «Pasar el progreso a otro dispositivo».
- La voz usa la síntesis de voz del propio dispositivo.
- Las tipografías se cargan desde Google Fonts. Si un portal no permite conexiones externas, el juego usa las fuentes del sistema.

ALINEACIÓN CURRICULAR (resumen)
- LOMLOE (Real Decreto 157/2022): los retos del Planeta Números están agrupados por sentidos matemáticos
  (numérico, algebraico, de la medida, espacial y estocástico). El Planeta Código trabaja el pensamiento
  computacional: secuencias, bucles, condicionales, funciones y depuración.
- CSTA PK–12 (2026): algoritmos y programación, depuración, e iniciación a la IA y sus sesgos (Laboratorio de IA).
- Common Core (EE. UU.): cada área indica sus códigos en el informe de Familias y docentes
  (por ejemplo K.CC, 1.OA, 2.NBT, 3.OA, 3.NF, 2.MD.8, 3.MD.7–8, 2.MD.10).
- El informe por estándares se puede copiar o descargar en CSV desde Familias y docentes.

PENDIENTE (FASE 2, NECESITA SERVIDOR)
- Panel docente con códigos de clase.
- Cuentas y sincronización automática (RGPD / COPPA).


=== ENGLISH ===

KIT CONTENTS
- index.html .............. The full game (Spanish and English).
- manifest.webmanifest .... Lets players install the game as an app.
- sw.js ................... Service worker: the game works offline after the first visit.
- icon-192.png, icon-512.png  App icons.

HOW TO PUBLISH
1. Upload all 5 files to the same folder on your server, e.g. https://novarisegames.com/novaquest/
2. It must be served over HTTPS for offline play and installing; the game itself works either way.
3. Direct link in English: index.html?lang=en

EMBED
<iframe src="https://novarisegames.com/novaquest/index.html?lang=en" width="100%" height="900"
        style="border:0;max-width:1200px" allow="fullscreen" title="Planeta Nova"></iframe>

PRIVACY
No sign-up, no ads, no data sent anywhere. Progress stays in the child's browser (localStorage).
Voice uses the device's own speech synthesis.
