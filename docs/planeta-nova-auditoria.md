# Planeta Nova · Auditoría de diciembre de 2026

Revisión completa del juego (`novaquest/index.html`), el panel docente (`novaquest/docente.html`), la página de privacidad y la configuración de Supabase.

## Qué se comprobó

| Área | Cómo | Resultado |
|---|---|---|
| Errores de JavaScript | Recorrido automático por todas las pantallas (portada, mapa, 17 temas de mates, programación, IA, taller, tienda, logros, ajustes, familias) en español e inglés, móvil (390 px) y escritorio (1280 px) | 0 errores |
| Preguntas de matemáticas | 34.560 preguntas generadas: 16 temas × 3 edades × 9 niveles × 2 idiomas × 40 | 0 fallos: la respuesta siempre está entre las opciones, sin opciones repetidas ni textos rotos |
| Niveles de programación | Simulador del motor del juego con una solución de referencia por nivel | Los 24 niveles se pueden resolver con los bloques que piden las 3 estrellas; los niveles de «arreglar el bug» empiezan con un programa que falla |
| Accesibilidad | axe-core (WCAG 2.1 AA) en cada pantalla del juego, el panel y la privacidad | De 9 tipos de fallo a 0 |
| Textos | Comparación de todas las claves de traducción ES/EN | Sin textos que falten en ningún idioma |
| Diseño adaptable | Anchos de 320 a 1280 px | Sin desbordes horizontales; cabecera en una sola línea en móvil |
| HTML | html-validate | Corregido el contenido no válido dentro de botones y el nombre del logo |
| Flujo real | Panel docente → clase → alumnado → unirse desde el juego → jugar → progreso en el panel → otro dispositivo | Funciona de principio a fin con Supabase en producción |

## Qué se arregló

**Accesibilidad**
- Contraste suficiente en los iconos de los temas, las opciones de respuesta, los bloques de programación, los niveles bloqueados, los logros pendientes y los botones de borrar del panel.
- Zona principal (`<main>`) y título de nivel 1 en todas las pantallas.
- Ventanas emergentes con nombre accesible, cierre con Escape, foco atrapado dentro y devuelto al cerrar.
- Avisos («¡Logro desbloqueado!») anunciados a lectores de pantalla y colocados arriba cuando hay una ventana abierta, para que no tapen sus botones.
- Botón de idioma, logo y botones de las tarjetas de planeta con nombres accesibles correctos.
- Las preguntas de las puertas mágicas se pueden responder con las teclas 1–4.
- Panel docente: pestañas de acceso, enlace «He olvidado mi contraseña», cabecera de la columna de acciones y ventanas emergentes.

**Contenido y privacidad**
- El pie de página y los ajustes ya no dicen que el progreso «solo se guarda en este dispositivo»: explican el modo clase y enlazan a la página de privacidad.
- Correo de contacto completado en la página de privacidad.
- Correos de Supabase en español con el diseño de Planeta Nova (confirmar cuenta, cambiar contraseña, cambiar correo). Si la cuenta no es de docente, muestran la marca NovaRise Games.

**Diseño**
- Cabecera compacta en móviles (antes ocupaba dos líneas).
- Logo de la portada en dos líneas sin solaparse en ningún ancho.

**Publicación y SEO**
- Imagen para compartir en redes (`og-image.png`, 1200×630), enlace canónico, `hreflang` absolutos y datos estructurados (schema.org `VideoGame` + `LearningResource`).
- Manifiesto de la app con categorías y con iconos normales y adaptables por separado.
- La página de privacidad también funciona sin conexión.
- Nueva prueba automática `tests/planeta-nova-levels.test.cjs` que comprueba en cada cambio que todos los niveles tienen solución.

## Pendiente (requiere acción del propietario)

1. **Borrado automático de datos antiguos.** La página de privacidad promete borrar el alumnado inactivo a los 18 meses. Hay que activarlo una vez en Supabase › SQL Editor:
   ```sql
   create extension if not exists pg_cron with schema pg_catalog;
   select cron.schedule('nq-purge-inactive', '17 3 * * 0', 'select public.nq_purge_inactive()');
   ```
2. **Remitente de correo con dominio propio.** Los correos salen de una dirección @gmail.com a través de Brevo y Gmail puede mandarlos a Spam. Se recomienda un dominio propio con SPF y DKIM.
3. **Revisión legal.** Antes de usarlo con colegios: revisión del aviso de privacidad por un profesional y contrato de encargado del tratamiento con los centros.
