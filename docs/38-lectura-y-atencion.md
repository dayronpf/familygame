# 38 · Ideas a futuro: que los niños lean mejor y que la app les guste más

**Estado:** solo ideas e investigación (19-nov-2026). No están en el lanzamiento. El plan maestro ([31](31-plan-de-lanzamiento.md)) las tiene en la **Etapa C**.

Hay dos metas:

1. **Que los niños mejoren su lectura** con la app, **sin pagar por cada uso**: sin IA en la nube y sin tokens.
2. **Captar y mantener la atención** de los más pequeños con color, movimiento y personajes vivos, para crear el hábito de leer y transmitir los valores. Todo eso **sin desvelarlos**, porque es una app para dormir.

---

## 1. Lectura sin costo por uso

### Qué hacen otras apps

| App | Cómo ayuda a leer | ¿Cuesta por uso? |
|---|---|---|
| **Epic! (Read-To-Me)** | Voz grabada; cada palabra se resalta mientras suena ([soporte](https://support.getepic.com/hc/en-us/articles/360027662011-Do-Read-to-Me-books-offer-word-highlighting)) | No |
| **Google Read Along (Bolo)** | El niño lee en voz alta y el teléfono lo escucha **sin internet ni servidores** ([Google](https://blog.google/products-and-platforms/products/education/early-access-read-along/), [Android Developers](https://android-developers.googleblog.com/2020/06/on-device-ML-design-insights.html)) | No |
| **Readmio** | Escucha al adulto leer y lanza sonidos; dice funcionar sin conexión y sin guardar audio ([App Store](https://apps.apple.com/app/id1473021827)) | No |
| **Ello** | Un modelo propio entrenado con voces de niños corrige cada sonido ([Ello](https://www.ello.com/the-reading-coach)) | Sí (caro de hacer) |
| **Amazon Reading Sidekick** | Alexa escucha y anima; todo pasa por la nube ([TechCrunch](https://techcrunch.com/2021/06/29/amazon-introduces-reading-sidekick-a-kids-reading-companion-for-alexa-and-voice-profiles-for-kids)) | Sí |
| **Apps silábicas en español** ([Silabario](https://apps.apple.com/us/app/aprender-a-leer-silabario/id1198421649), [Lee Paso a Paso](https://apps.apple.com/es/app/lee-paso-a-paso-2/id683368426), [Leo con Grin](https://apps.apple.com/es/app/aprender-a-leer-1-con-grin/id932280561)) | Sílabas, palabras cortas y niveles; todo con contenido fijo | No |

**Conclusión:** las apps que de verdad ayudan sin gastar por uso hacen dos cosas.

- Resaltan cada palabra a la par de la voz grabada.
- Escuchan al niño **en el propio teléfono**.

Las que usan IA en la nube (Ello, Amazon) cuestan por cada uso. No nos convienen.

### Propuestas, en orden

| # | Idea | Qué es | Esfuerzo | Costo por uso |
|---|---|---|---|---|
| L1 | **Karaoke** | La palabra que suena se ilumina. Los tiempos de cada palabra se sacan **una sola vez** al grabar el audio, porque ElevenLabs los devuelve, y se guardan con el cuento. | M | Ninguno |
| L2 | **Toca y oye** | Al tocar una palabra, se separa en sílabas de colores y suena con la misma voz grabada. | S/M | Ninguno |
| L3 | **Sílabas** | Separador de sílabas en español con reglas y una lista corta de excepciones. Sirve para L2 y para la letra grande. | S | Ninguno |
| L4 | **Primeras palabras** | En «Leemos juntos», el adulto lee y algunas palabras fáciles quedan marcadas para que **el niño las diga**. No usa micrófono. | M | Ninguno |
| L5 | **Niveles y preguntas** | Cada cuento lleva su nivel de lectura y 2 o 3 preguntas con dibujos. Son opcionales y van **antes** del cuento o de día. | S/M | Ninguno |
| L6 | **El cuento te escucha** *(experimento)* | El teléfono escucha la lectura **sin internet** (`speech_to_text` con `onDevice`) y avanza o lanza sonidos. No pone nota; solo acompaña. Primero en Android. El micrófono lo activa el adulto, no se guarda audio y se declara en Play Familias. | L | Ninguno |

**Riesgos:**

- **L1:** el resaltado puede quedar desfasado; hay que revisarlo.
- **L3:** los diptongos y hiatos pueden separarse mal; se cubren con pruebas.
- **L6:** reconoce peor la voz de los niños, no todos los teléfonos lo permiten sin internet y los datos del micrófono de niños son sensibles. Por eso queda como experimento y nunca para calificar.

---

## 2. Atención: color y movimiento, pero que al final se duerman

### Lo que dice la evidencia

- **Ritmo rápido:** después de 9 minutos de una caricatura muy rápida, niños de 4 años rindieron peor en atención y autocontrol ([Lillard y Peterson, 2011](https://uva.theopenscholar.com/files/early-development-lab/files/the_immediate_impact_8.pdf)).
- **CoComelon:** atrapa con un corte cada 1 a 3 segundos, pero los preescolares **aprenden menos** con tantos cortes ([resumen de la revisión de UCLA](https://www.netinfluencer.com/moonbug-taps-ucla-research-partnership-to-counter-cocomelon-overstimulation-claims/)).
- **Cuentos digitales:** la animación, la música y la voz que **acompañan la historia** ayudan a entenderla. En cambio, los botones y juegos **dentro** de la página distraen y empeoran la comprensión ([Takacs, Swart y Bus, 2015](https://journals.sagepub.com/doi/pdf/10.3102/0034654314566989)).
- **La AAP (Academia Estadounidense de Pediatría):** recomienda alrededor de 1 hora diaria de pantalla de calidad entre los 2 y 5 años, mejor acompañada, y sin pantallas antes de dormir.
- **Disney:** sus principios de animación dan vida con pocos movimientos bien hechos. Los más útiles aquí son estirar y encoger, anticipación, entrar y salir suave, movimientos secundarios como respirar y parpadear, y exageración.

### El modelo: una «curva de energía»

Mucha energía **antes** del cuento; **cada vez más calma** durante el cuento; y al final, a dormir.

| Momento | Energía | Cómo se ve |
|---|---|---|
| Inicio y Explorar | Alta | Colores vivos, cosas que se mueven y suenan al tocarlas, la mascota salta |
| Elegir el cuento | Media | Portadas con movimiento suave |
| Primera parte del cuento | Media-baja | Animación lenta, sin botones para tocar en la página |
| Final del cuento | Baja | Colores más cálidos y oscuros, menos movimiento, música más lenta |
| Cierre | Muy baja | La mascota bosteza y se duerme, la pantalla se apaga y sigue solo el audio |

### Propuestas, en orden

| # | Idea | Qué es | Esfuerzo | Costo por uso |
|---|---|---|---|---|
| A1 | **Curva de energía** | Cada escena lleva un valor de energía que va de 1 a 0,2 y baja la velocidad de los dibujos, el brillo, el color y la música hacia el final. | S/M | Ninguno |
| A2 | **Mascota** | Un compañero propio, animado con los principios de Disney. En el inicio salta al tocarlo; en el cuento respira y mira; al final bosteza y se duerme. | M | Ninguno |
| A3 | **Inicio que se toca** | En el inicio y en Explorar, las estrellas, la luna y los personajes se mueven y suenan al tocarlos. **No hay nada de esto dentro del cuento.** | S/M | Ninguno |
| A4 | **Premio de la mañana** | Al terminar un cuento se gana una pegatina que **se ve al abrir la app al día siguiente**. Las rachas no castigan: nunca dice «perdiste tu racha». | S | Ninguno |
| A5 | **Final solo audio** | La pantalla se va a negro sola y la voz sigue, con temporizador. | S | Ninguno |
| A6 | **Aviso para el adulto** | En Ajustes se muestra el tiempo de pantalla del día y, a cierta hora, se sugiere usar solo audio. | S | Ninguno |

### Cómo saber si funciona, sin datos personales

Se usan contadores en el teléfono o totales sin identificador. Se mide:

- cuántos cuentos se terminan y en qué página se abandonan;
- cuántas noches por semana hay al menos un cuento;
- cuánto se usa el modo solo audio.

Una idea **funciona** si se terminan más cuentos y **no** aumenta la cantidad de cuentos seguidos por noche. Si aumenta, sería señal de que la app los está desvelando.

---

## Orden sugerido

1. **A1, A5 y L3:** son pequeñas y no requieren contenido nuevo.
2. **L1 y L2:** el karaoke con toca y oye. Es lo más visible para «aprender a leer», y hay que regenerar los tiempos del audio.
3. **A2 y A3:** la mascota y el inicio que se toca. Necesitan diseño de personaje.
4. **A4, L4 y L5.**
5. **L6:** solo como experimento en Android.
