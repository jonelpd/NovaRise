Planeta Nova: Mates y Código · Math & Code — v6 (diciembre 2026)
Un juego de NovaRise Games · A NovaRise Games title
Juego en línea: https://jonelpd.github.io/NovaRise/novaquest/

=== ESPAÑOL ===

QUÉ ES
Juego educativo gratuito para niños y niñas de 6 a 12 años, en español e inglés:
- Planeta Números: 16 temas de matemáticas con dificultad adaptativa (contar, sumas, restas,
  multiplicar, dividir, comparar, recta numérica, fracciones, número escondido, patrones, la hora,
  dinero, geometría, gráficos, problemas y gran mezcla) y un repaso con los fallos.
- Planeta Código: 30 niveles de programación por bloques (secuencias, bucles, puertas con
  preguntas, sensores, funciones, bucles dobles y depuración), con 5 jefes, un Laboratorio de IA y un taller
  para crear y compartir mapas propios.
- Planeta Enigma: retos de lógica con series de figuras, «¿cuál no encaja?», balanzas,
  balanzas encadenadas, sudokus de 4×4 y 6×6, «¿quién es quién?», símbolos secretos y la
  torre de Hanói, con la Esfinge como jefa final y el Búho como mascota.
- Motivación: duelos contra criaturas y jefes con escudo, 10 mascotas que evolucionan, eventos
  semanales, estrellas, monedas, tienda para el robot, 20 logros, misión diaria y la historia
  de la nave de Nova.
- Accesibilidad: voz que lee en voz alta, letra de fácil lectura, alto contraste, menos
  movimiento, modo sin prisa y atajos de teclado (1–4 para responder).
- Panel docente gratuito: clases con código, tareas con fecha límite, informe semanal para
  familias, duelo de clase en el proyector, progreso por alumno y por estándares
  (también razonamiento lógico), tarjetas
  imprimibles y exportación a CSV.

CONTENIDO DEL KIT
- index.html .............. El juego completo (español e inglés).
- docente.html ............ Panel docente (necesita conexión a internet).
- privacidad.html ......... Información de privacidad para familias y centros.
- manifest.webmanifest .... Permite instalar el juego como app en móvil, tablet u ordenador.
- sw.js ................... Service worker: el juego funciona sin conexión tras la primera visita.
- icon-192.png, icon-512.png  Iconos de la app.
- portada-*.webp/.jpg ..... Ilustración de la portada (español y, con «-en-», inglés).
- og-image.png ............ Imagen para compartir en redes (1200×630).

CÓMO PUBLICARLO
1. Sube todos los archivos a la misma carpeta de tu servidor, por ejemplo:
   https://tu-dominio.com/planeta-nova/
2. Tiene que servirse por HTTPS. Sin HTTPS el juego funciona, pero no el modo sin conexión
   ni la instalación como app.
3. Enlace directo en inglés: index.html?lang=en · En español: index.html?lang=es
4. Si cambias de dominio, actualiza en index.html las direcciones de «canonical», «og:url» y
   «og:image» (están al principio del archivo).

INSERTARLO EN OTRA PÁGINA O PORTAL
<iframe src="https://jonelpd.github.io/NovaRise/novaquest/" width="100%" height="900"
        style="border:0;max-width:1200px" allow="fullscreen" title="Planeta Nova"></iframe>
(Dentro de un iframe el juego funciona igual; la instalación como app solo se ofrece al abrirlo
directamente.)

PRIVACIDAD
- Para jugar no hay registro ni anuncios.
- Sin clase, el progreso se guarda solo en el navegador del niño (localStorage).
- Con clase (códigos del docente), el progreso se guarda también en el servidor de la clase
  para que el docente lo vea. Del alumnado no se guarda ningún correo ni contraseña: solo el
  alias que elige el docente (se recomienda nombre de pila o apodo) y su progreso.
- La voz usa la síntesis de voz del propio dispositivo.
- Detalles completos en privacidad.html.

ALINEACIÓN CURRICULAR (resumen)
- LOMLOE (Real Decreto 157/2022): los retos del Planeta Números se agrupan por sentidos
  matemáticos (numérico, algebraico, de la medida, espacial y estocástico).
- Common Core (EE. UU.): el panel docente muestra el progreso por estándares (K.CC, 1.OA, 2.NBT,
  3.OA, 3.NF, 2.MD, 3.MD, 2.G…).
- CSTA (pensamiento computacional): algoritmos, bucles, condicionales, funciones, depuración
  e iniciación a la inteligencia artificial.

=== ENGLISH ===

WHAT IT IS
A free educational game for children aged 6–12, in Spanish and English: adaptive math
(16 topics plus review), 30 block-coding levels with bosses, an AI lab and a map workshop,
rewards and a free teacher dashboard with class codes, standards reports and CSV export.

KIT CONTENTS
index.html (game), docente.html (teacher dashboard, needs internet), privacidad.html (privacy
notice), manifest.webmanifest + sw.js (install as app, offline play), icon-192.png,
icon-512.png, portada-* (cover art in Spanish and English), og-image.png (social preview 1200×630).

HOW TO PUBLISH
Upload all files to one folder and serve over HTTPS. Direct links: index.html?lang=en or
index.html?lang=es. If you move domains, update the canonical, og:url and og:image URLs at the
top of index.html. Embed with the iframe shown above.

PRIVACY
No sign-up or ads to play. Without a class, progress stays in the child’s browser. With a class,
progress is also stored so the teacher can see it; no student email or password is stored, only the alias chosen by the teacher and the progress.
See privacidad.html.
