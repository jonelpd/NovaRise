# Planeta Nova · Fase 2: clases, panel docente y progreso sincronizado

Fecha: 3 de diciembre de 2026 · Estado: listo para activar (falta ejecutar el SQL en Supabase)

## Qué añade

| Pieza | Archivo | Para qué |
|---|---|---|
| Base de datos | `supabase/novaquest-fase2.sql` | Tablas, permisos (RLS) y funciones. Se ejecuta una vez. |
| Panel docente | `novaquest/docente.html` | Cuenta de docente, clases, alumnado, códigos, informes, CSV y tarjetas. |
| Juego | `novaquest/index.html` | «Tengo un código de clase», sincronización automática y la sección «Mi clase» en Ajustes. |
| Privacidad | `novaquest/privacidad.html` | Información para familias y docentes (ES/EN). |
| Pruebas | `tests/novaquest-phase2.test.cjs`, `tests/novaquest-db.test.sql` | Seguridad estática y pruebas reales de RLS en PostgreSQL (workflow `novaquest.yml`). |

## Cómo funciona

```
Docente ──(correo + contraseña, Supabase Auth)──► docente.html ──RLS──► nq_teachers / nq_classes / nq_students / nq_progress (lectura)
Alumno  ──(código de clase + código de alumno)──► juego ──RPC──► nq_student_join / pull / sync / leave ──► nq_progress
```

- **El alumnado no tiene cuenta.** El docente escribe un alias (nombre de pila, apodo o número de lista) y la base de datos genera un código de 5 caracteres. El código de clase tiene 6. Se usan caracteres sin ambigüedad: no hay I, O, 0 ni 1.
- Al unirse, el dispositivo recibe un **token aleatorio de 256 bits**. En la base de datos solo se guarda su hash SHA-256, y cada alumno puede tener como máximo 10 dispositivos.
- El juego **sigue funcionando sin conexión**. Sincroniza al volver al mapa, al terminar retos y al cerrar la pestaña. Si falla la red, lo reintenta más tarde. La fusión de progreso usa el máximo de cada estrella o nivel y la unión de logros y piezas, así que nunca se pierde nada.
- Cada docente **solo ve sus clases**. El alumnado **no puede leer ninguna tabla**: solo ejecutar 4 funciones.

## Datos que se guardan

| Quién | Datos | Dónde |
|---|---|---|
| Docente | correo, contraseña (hash, gestionada por Supabase Auth), nombre, centro (opcional) | `auth.users`, `nq_teachers` |
| Alumno | alias, código, franja de edad, fecha de última actividad | `nq_students` |
| Progreso | lista cerrada: `stats`, `mathBest`, `mathLvl`, `code`, `ach`, `parts`, `flags`, `coins`, `age`, `lang`, `reviewDue`, `lastActivity` (máx. 32 KB) | `nq_progress` |
| Dispositivo | hash del token y fechas | `nq_devices` |

El servidor descarta cualquier campo que no esté en la lista: las pruebas comprueban que un `name` o un `email` enviados no se guardan.

## Medidas de seguridad (verificadas en las pruebas)

- RLS activado en las 6 tablas, con políticas solo para el docente propietario.
- `anon` sin permisos sobre las tablas. `authenticated` solo puede actualizar las columnas permitidas, y nunca los códigos.
- Los códigos los genera siempre un trigger: el docente no puede elegirlos ni cambiarlos.
- Las funciones `SECURITY DEFINER` llevan `search_path` fijo.
- Bloqueo de 15 minutos tras 15 intentos fallidos con el mismo código de clase.
- Una clase archivada deja de aceptar sincronizaciones.
- Al borrar una clase se borran en cascada su alumnado, su progreso y sus dispositivos.
- Conservación: `nq_purge_inactive()` borra al alumnado sin actividad durante 18 meses y las clases archivadas hace más de 12 meses.

## Puesta en marcha (unos 15 minutos)

1. **Región del proyecto.** En Supabase, abre Project Settings › General y comprueba la región del proyecto `spaafpqczvqahhwjxxrz`. Para datos escolares de la UE, lo recomendable es una región europea. Si no lo es, valora crear un proyecto nuevo en la UE solo para Planeta Nova y cambiar la URL y la clave publicable en `novaquest/index.html` y `novaquest/docente.html`.
2. **Base de datos.** Abre SQL Editor, pega el contenido de `supabase/novaquest-fase2.sql` y pulsa Run. Se puede volver a ejecutar sin perder datos.
3. **Acceso de docentes.** En Authentication › URL Configuration, añade a Redirect URLs `https://jonelpd.github.io/NovaRise/novaquest/docente.html`. Deja activada la confirmación por correo, en Authentication › Providers › Email.
4. **Borrado automático (opcional).** Activa la extensión `pg_cron` en Database › Extensions y ejecuta:
   `select cron.schedule('nq-purge-inactive', '17 3 * * 0', 'select public.nq_purge_inactive()');`
5. **Privacidad.** Completa el correo de contacto en `novaquest/privacidad.html` (está marcado en amarillo).
6. **Prueba real:**
   1. Crea una cuenta en `docente.html`.
   2. Confirma el correo y crea una clase.
   3. Añade un alumno y anota sus códigos.
   4. En el juego, pulsa «Tengo un código de clase», juega un reto y vuelve al mapa.
   5. Recarga el panel: deberían aparecer sus aciertos.

## Antes de ofrecerlo a colegios

- Que un profesional jurídico revise la información de privacidad y prepare un **contrato de encargo del tratamiento**: el centro es el responsable y NovaRise el encargado. Este documento no es asesoramiento legal.
- Si hay alumnado de EE. UU., que se revise el cumplimiento de COPPA y FERPA para el uso escolar.
- Que un experto en didáctica revise la correspondencia de cada reto con LOMLOE y Common Core antes de anunciarla.
