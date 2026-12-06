# Ideas para el nuevo videojuego

> Solo estamos apuntando ideas. Todavía no hay nada decidido ni programado.

## Concepto general
- Juego en el que construyes robots juntando cajas y otras piezas, y luego peleas contra otros jugadores.
- **Tú controlas el robot** directamente durante la pelea.

## Partes del robot (las ideas de ahora mismo)
- **Cajas:** son la base. Sobre ellas se ponen las demás piezas. Si se te acaban todas, pierdes.
- **Cabina:** es el punto desde donde la cámara ve el mundo.
- Además van las demás piezas (motores, ruedas, armas, turbinas...; ver la lista de abajo).

## Cámara
- Se puede jugar en **tercera persona** o en **primera persona** (desde la cabina).
- Se cambia entre las dos con un botón del teclado o del mando.

## Plataformas
- **Plataforma principal: computadora (PC).** La experiencia estándar está pensada para PC, porque tiene más capacidad.
- **Consolas (PlayStation y otras):** también se contemplan.
- **Teléfono:** de momento se descarta, por la cantidad de combinaciones de piezas (gasto de batería y de memoria RAM).

## Estilo gráfico
- **Animado**, para que sea apto para todo el mundo.
- Estilo **de bloques/cúbico**, más o menos parecido a Minecraft, pero con **colores más brillantes** para que atraiga más a la gente.

## Construcción del robot
- El robot se arma con **cajas**, pero no todas las cajas son iguales: cada una es un tipo de pieza.
- Tipos de piezas que se han mencionado:
  - **Estructura:** cajas.
  - **Movimiento y estabilidad:** servomotores, giroscopios, articulaciones, ruedas.
  - **Armas:** espadas, cañones y otras armas parecidas.
  - **Propulsión y vuelo:** turbinas, motores (para ir más rápido), planeadores.
- **Mejoras (upgrades):** se puede subir la calidad de las cajas/piezas.
- **Vuelo:** el robot puede llegar a volar si tiene las mejoras suficientes (planeadores, turbinas, motores).
- **El diseño importa:** cada diseño tiene ventajas y defectos. Por ejemplo, uno es menos aerodinámico pero puede volar.
- **Forma libre:** no tiene que ser un robot con forma humana. Puedes convertirlo en un carro, un avión o lo que quieras, según tu forma de jugar, siempre que respete la estética del juego.

## Armas
- Armas principales previstas por ahora:
  - **Espada**
  - **Pistola**
  - **Escopeta**
  - **Lanza**
- (También se había mencionado el **cañón**.)

## Dónde se pelea: tierra, aire y agua
- Se puede pelear **en tierra**, **en el aire** (si el robot tiene turbinas) y **bajo el agua**.
- **Equilibrio tierra-aire:** los robots no pueden volar para siempre.
  - Tienen un **tanque de combustible/energía** que se gasta mientras vuelan.
  - El tanque se **rellena poco a poco cuando no están volando**.
- **Bajo el agua:**
  - **Todos los robots pueden sumergirse.**
  - Puedes convertir tu robot en un **submarino**: si está adaptado para el agua, **se mueve más rápido** allí que los demás.

## Jugador, nivel y dinero
- El jugador se crea un **usuario/avatar** y empieza con un robot.
- Al empezar te dan **piezas iniciales**, para que nadie se quede atascado al principio.
- El robot/jugador tiene **nivel de experiencia** que va subiendo al jugar.
- **Cada vez que subes de nivel te dan dinero.**
- El dinero se usa para comprar piezas nuevas y mejoras.
- El nivel queda guardado en el perfil del usuario.
- El robot **se guarda** entre partidas: si pierdes, vuelves a jugar con el mismo robot.
- La idea es aprender de cada derrota: ver qué fallos tiene el diseño de tu robot y probar nuevas estrategias.

## Taller y mercado
- **Taller de reparación:** lugar donde compras cosas para mejorar el robot.
- **Mercado al azar:** lo que se vende cambia cada cierto tiempo (por ejemplo, cada **30 minutos**).
  - Ejemplo: ahora puedes comprar un motor, 3 ruedas y 4 cajas; media hora después aparecen 2 turbinas y una espada.

## Lobby (zona segura)
- El **lobby es una zona segura**: allí nadie puede pelear.
- Desde el lobby ves varias opciones/mundos y puedes:
  - **Crear una partida**, o
  - **Buscar una partida** ya creada.

## Anunciar partidas
- Para que entre mucha gente: cuando alguien crea una partida, aparece un **cartel** con el nombre de quien la hizo, invitando a los demás a unirse.
- Así todo el mundo se entera de que hay una partida nueva y puede entrar.

## Crear una partida (editor de partida)
- Antes de crear la partida puedes personalizarla:
  - **Rango de nivel** para entrar (mínimo y máximo).
  - **Tamaño del mundo:** pequeño, mediano o grande.
  - **Modo de juego.**

## Modos de juego
1. **Battle Royale**
   - El mapa se genera **al azar** en cada partida.
   - Cada jugador aparece en un lugar distinto del mapa.
   - **Gana el último que quede vivo.**
2. **Pelea por clanes**
   - Los clanes se enfrentan entre sí.
   - **Gana el último clan que quede en pie.**
3. **Todos contra todos (sin final)**
   - Es una partida que nunca termina y que nadie gana.
   - La gente entra a pelear y **ganar experiencia** sin tener que esperar a que acabe una partida.
   - Si te destruyen, hay un **tiempo de espera (cooldown)** antes de poder volver a entrar.
- Los jugadores también podrán **construir sus propios mapas** (idea del principio; ver preguntas abiertas).

## Mapas
- El mapa se **genera proceduralmente**: todo al azar, al estilo de Minecraft.
- **El mapa no se puede romper ni modificar:** no se destruye terreno ni se construyen estructuras. Se queda tal como se generó.
- El terreno influye en la estrategia (hay que pensar dónde conviene pelear y dónde no):
  - **Árboles:** dificultan moverse.
  - **Hierba:** te hace ir más lento.
  - **Agua:** te frena si tu robot no está adaptado al agua.
- Por eso tiene sentido hacer robots más aerodinámicos o con menos resistencia al agua, para avanzar más rápido.

## Vida y daño
- **Cada caja del robot tiene su propia vida.**
- Si te rompen una caja, se cae todo lo que dependía de ella.
  - Ejemplo: una caja unida a una articulación del brazo. Si la rompen, el brazo se cae y ya no puedes usarlo. Si tenías un arma en ese brazo, también la pierdes.
- **Si pierdes todas las cajas, pierdes** y vuelves al lobby.

## Partidas equilibradas por nivel
- Problema: un jugador nuevo (nivel 1) sería destruido enseguida por los que llevan más tiempo.
- Solución: cada partida tiene un **rango de nivel** (mínimo y máximo), por ejemplo **del 15 al 20**.
  - Así hay partidas para gente nueva donde los de nivel alto no pueden entrar.
- El juego decide si puedes entrar mirando el nivel guardado en tu perfil.
- **Si subes por encima del máximo durante la partida** (por ejemplo, llegas a nivel 21 en una partida de 15 a 20), **te quedas** hasta que la partida termine. Lo que ya no puedes es volver a entrar en partidas de ese rango.

## Clanes
- Los jugadores pueden **crear un clan** y otros pueden unirse a él.
- Para crear un clan hay que **pagar** y además tener **cierto nivel** (se desbloquea al llegar a ese nivel).

## Comunicación
- **Mensajes rápidos:** pulsas un botón y aparecen 3 categorías:
  - **Ubicación:** por ejemplo, "vamos a proteger este punto mientras ellos van a este otro".
  - **Estrategia.**
  - **Comentario.**

## Preguntas abiertas (para decidir más adelante)
- ¿El nivel es del jugador o de cada robot? (¿Se puede tener más de un robot?)
- ¿Solo se gana dinero al subir de nivel, o también al ganar partidas, eliminar rivales, etc.?
- ¿El taller y el mercado son lo mismo o son lugares distintos? (¿El taller solo repara y el mercado vende?)
- ¿El robot se daña o se pierde al ser destruido? ¿Repararlo cuesta dinero?
- Al principio se dijo que los jugadores podrían **construir sus propios mapas**, pero ahora el mapa es procedural y no se puede modificar. ¿Se descarta la idea de construir mapas, o habrá un editor aparte para diseñar mapas antes de la partida?
- En el modo todos contra todos (que no termina), ¿qué pasa si alguien supera el nivel máximo? ¿Lo sacan, o se queda hasta que salga?
- ¿Hay algo que haga que el Battle Royale termine a tiempo (por ejemplo, una zona que se va cerrando) o puede durar lo que sea?
- ¿Habrá chat de voz o de texto además de los mensajes rápidos?
- ¿Qué nivel y cuánto dinero hacen falta para crear un clan? ¿Qué ventajas da estar en un clan?
- ¿Cómo se gana experiencia exactamente? ¿Por eliminar rivales, por quitar cajas, por sobrevivir, por ganar?
- ¿Hay una caja principal (como un "corazón" del robot) que, si se rompe, te elimina directamente? ¿O hay que romper todas las cajas?
- ¿Las cajas rotas se recuperan gratis al terminar la partida o hay que pagar la reparación en el taller?
- ¿La cabina se puede romper? Si te la rompen, ¿pierdes, o solo pasas a la cámara en tercera persona?
- ¿Se puede tener más de una cabina?
- ¿Dónde aparece el cartel de una partida nueva: en el lobby, como aviso para todos los jugadores conectados, o solo para los que pueden entrar por su nivel?
- ¿Qué piezas hacen que un robot esté "adaptado para el agua" (hélices, aletas...)?
- ¿Las armas funcionan igual bajo el agua? (Por ejemplo, ¿las pistolas disparan peor?)
- ¿El tanque de vuelo se puede mejorar para volar más tiempo (tanques más grandes, recarga más rápida)?
- ¿Qué pasa cuando se acaba el tanque en pleno vuelo: el robot cae, o planea si tiene planeadores?
- ¿Las consolas se hacen desde el principio o después de la versión de PC? ¿Podrán jugar juntos los de PC y los de consola?
- ¿Cuánto dura el cooldown del modo todos contra todos?
