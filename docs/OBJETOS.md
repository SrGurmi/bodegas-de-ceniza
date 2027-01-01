# Objetos de Bodegas de Ceniza

> Generado por `tools/generate_docs.gd` desde `game/item_table.gd`. No editar a mano.

70 objetos pasivos, 12 activos y 18 sinergias.

## Cómo funcionan

- **Pasivos**: se quedan contigo toda la partida; sus efectos se suman.
- **Activos**: solo llevas uno; se usa con **Espacio** y se recarga limpiando salas (las rayas de la barra). Si coges otro, el anterior se queda en el pedestal.
- **Sinergias**: ciertas parejas de pasivos dan un bonus extra al tenerlas juntas.
- **Calidad** (0-4): cuanto mayor, más raro es que aparezca.
- **Dónde salen**: Tesoro (sala dorada), Jefe (tras vencerlo), Tienda (10 monedas), Secreta.
- **Altar** (a veces): un objeto de Jefe que se paga con 1 corazón de vida (2 si es de calidad 3 o más). Nunca te deja sin el último.
- **Mesa de apuestas** (a veces): 3 monedas por tirada; puede dar monedas, corazón, bomba, llave, cofre o, rara vez, un objeto de Tesoro.

## Modos de disparo

Los efectos de varios objetos se combinan: unas lágrimas pueden ser a la vez teledirigidas, de fuego y explosivas.

| Modo | Qué hace | Objetos |
|---|---|---|
| **Teledirigidas** | Giran hacia el enemigo más cercano (alcance 220 px). | Imán de magnetita |
| **Perforantes** | Atraviesan enemigos; se rompen contra muros y rocas. | Aguja de plata |
| **Espectrales** | Atraviesan rocas y obstáculos. | Esencia espectral, Mortaja del maestro |
| **Rebote en muros** | Rebotan hasta 3 veces en muros y rocas. | Resina elástica |
| **Divisoras** | Al chocar se parten en 3 esquirlas (5 con Caleidoscopio). | Prisma roto |
| **Fuego** | Queman 2,5 s; daño por tick según tu daño. | Aceite de lámpara, Brasa eterna |
| **Veneno** | Envenenan 4 s; daño lento pero largo. | Belladona, Veneno de escorpión |
| **Hielo** | Ralentizan al enemigo 2,5 s. | Escarcha de nitro |
| **Confusión** | 35 % (+suerte) de confundir: el enemigo deambula sin perseguirte. | Polvo de ensueño |
| **Explosivas** | Explotan al chocar o caer (radio 40 px). No te dañan. | Pólvora húmeda |
| **Relámpago** | Saltan a 3 enemigos cercanos con la mitad de daño. | Bobina de cobre |
| **Ricochet** | Al dar a un enemigo, rebotan hacia otro (2 veces, -20 % daño). | Canica de mercurio |
| **Onda** | Avanzan ondulando. | Péndulo de latón |
| **Bumerán** | Llegan lejos y vuelven a ti. | Bumerán de hueso |
| **Órbita** | Dan una vuelta alrededor de Nix antes de salir disparadas. | Anillo de Saturno |
| **Crecientes** | Crecen y pegan más cuanto más vuelan (hasta x2,4). | Fermento vivo |
| **Aceleradas** | Aceleran en vuelo (hasta x2,2) y pegan más cuanto más rápidas. | Cola de cometa |
| **Minas** | Al acabar el recorrido se quedan flotando 3 s como minas. | Semillas de cardo |
| **Críticos** | 12 % (+3 % por suerte) de golpe crítico x3. | Ojo de búho |
| **Empuje** | Empujan con fuerza al enemigo. | Puño de bronce, Sal de ceniza |
| **Midas** | Doradas: el enemigo golpeado puede soltar una moneda al morir (35 % + suerte). | Pan de oro |
| **Vampiro** | 4 % de curar medio corazón al golpear. | Diente de murciélago |

**Multidisparo**: con 2 lágrimas salen en paralelo; con 3 o más, en abanico de 9° entre ellas. Las lágrimas extra se suman entre objetos.
**Direcciones**: por defecto disparas en 4 direcciones; en Opciones puedes activar 8.

## Modificadores de disparo (26)

| Objeto | Frase | Efecto | Calidad | Sale en |
|---|---|---|---|---|
| **Aceite de lámpara** | Lágrimas ardientes | lágrimas: fuego | 2 | Tesoro, Secreta |
| **Belladona** | Lágrimas venenosas | lágrimas: veneno | 2 | Tesoro, Secreta |
| **Escarcha de nitro** | Lágrimas heladas | lágrimas: hielo | 1 | Tesoro |
| **Imán de magnetita** | Lágrimas teledirigidas | lágrimas: teledirigidas | 3 | Tesoro, Jefe |
| **Aguja de plata** | Atraviesa enemigos | lágrimas: perforantes, +0,3 daño | 2 | Tesoro, Tienda |
| **Esencia espectral** | Atraviesa rocas | lágrimas: espectrales | 1 | Tesoro, Secreta |
| **Resina elástica** | Rebotan en los muros | lágrimas: rebote en muros, +60 alcance | 1 | Tesoro |
| **Prisma roto** | Se parten al chocar | lágrimas: divisoras | 2 | Tesoro, Secreta |
| **Pólvora húmeda** | Lágrimas explosivas | lágrimas: explosivas, cadencia x0,7 | 4 | Tesoro, Jefe |
| **Bobina de cobre** | Relámpagos encadenados | lágrimas: relámpago | 3 | Tesoro, Jefe |
| **Péndulo de latón** | Lágrimas ondulantes | lágrimas: onda, +0,4 daño | 1 | Tesoro |
| **Bumerán de hueso** | Vuelven a ti | lágrimas: bumerán, +40 alcance | 1 | Tesoro |
| **Fermento vivo** | Crecen en el aire | lágrimas: crecientes, +40 alcance | 2 | Tesoro, Tienda |
| **Ojo de búho** | Golpes críticos | lágrimas: críticos, +0,5 suerte | 2 | Tesoro, Secreta |
| **Cola de cometa** | Lágrimas que aceleran | lágrimas: aceleradas | 2 | Tesoro, Jefe |
| **Semillas de cardo** | Lágrimas que esperan | lágrimas: minas, +40 alcance | 2 | Tesoro, Secreta |
| **Canica de mercurio** | Saltan de enemigo en enemigo | lágrimas: ricochet | 3 | Tesoro, Jefe |
| **Puño de bronce** | Lágrimas que empujan | lágrimas: empuje, +0,5 daño | 1 | Tesoro, Tienda |
| **Polvo de ensueño** | Confunde a los enemigos | lágrimas: confusión | 2 | Tesoro, Secreta |
| **Pan de oro** | Los enemigos sueltan monedas | lágrimas: midas | 2 | Tesoro, Tienda, Secreta |
| **Diente de murciélago** | Golpear te cura | lágrimas: vampiro | 3 | Tesoro, Secreta |
| **Anillo de Saturno** | Las lágrimas te rodean | lágrimas: órbita, +60 alcance | 2 | Tesoro |
| **Veneno de escorpión** | Pica fuerte y envenena | lágrimas: veneno, +1,5 daño, -0,3 cadencia | 3 | Jefe, Secreta |
| **Brasa eterna** | Nunca se apaga | lágrimas: fuego, +0,5 daño | 2 | Tesoro, Jefe |
| **Mortaja del maestro** | La piedra no te detiene | lágrimas: espectrales, +60 alcance | 2 | Tesoro, Secreta |
| **Sal de ceniza** | Lágrimas pesadas | lágrimas: empuje, +0,7 daño, -20 vel. lágrima | 1 | Tesoro, Tienda |

## Dirección y multidisparo (5)

| Objeto | Frase | Efecto | Calidad | Sale en |
|---|---|---|---|---|
| **Lentes gemelas** | Doble disparo | cadencia x0,85, +1 lágrimas extra | 3 | Tesoro, Jefe |
| **Tres retortas** | Triple disparo | cadencia x0,6, +2 lágrimas extra | 3 | Tesoro, Jefe |
| **Ojo en la nuca** | Disparas también hacia atrás | dispara también hacia atrás | 2 | Tesoro, Jefe |
| **Rosa de los vientos** | Disparas en cruz | cadencia x0,85, dispara en las cuatro direcciones a la vez | 3 | Tesoro, Jefe |
| **Ojos de araña** | Cuádruple disparo | cadencia x0,55, +3 lágrimas extra | 4 | Tesoro, Jefe |

## Estadísticas (23)

| Objeto | Frase | Efecto | Calidad | Sale en |
|---|---|---|---|---|
| **Ojo de tritón** | Mira con más malicia | +0,7 daño | 1 | Tesoro, Jefe |
| **Raíz de mandrágora** | Grita, pero cura | +1 corazón máx., +2 cura (½) | 1 | Tesoro, Jefe |
| **Sal de amonio** | Lágrimas más rápidas | +0,6 cadencia | 1 | Tesoro, Tienda |
| **Botas de mercurio** | Pies ligeros | +35 velocidad | 1 | Tesoro, Tienda |
| **Lente de cuarzo** | Más alcance | +40 vel. lágrima, +80 alcance | 1 | Tesoro, Tienda |
| **Herradura oxidada** | La suerte sonríe | +1 suerte | 1 | Tesoro, Tienda, Secreta |
| **Corazón de piedra** | Duro y pesado | +2 corazón máx., +4 cura (½), -20 velocidad | 1 | Tesoro, Jefe |
| **Azufre puro** | Huele a infierno | daño x1,5, -0,2 cadencia | 3 | Tesoro, Jefe |
| **Cuerno molido** | Lágrimas con cuerpo | +1 daño, tamaño x1,25 | 2 | Tesoro, Jefe |
| **Destilado aguado** | Mucho, pero flojo | daño x0,55, +3,2 cadencia, tamaño x0,8 | 2 | Tesoro |
| **Pluma de cuervo** | ¡Vuelas! | +15 velocidad, vuelas sobre rocas, pinchos y fosos | 3 | Tesoro, Jefe |
| **Sangre de dragón** | Arde por dentro | +1 corazón máx., +2 cura (½), +1 daño | 3 | Jefe |
| **Mortero y mazo** | Lágrimas enormes | +0,8 daño, -40 vel. lágrima, tamaño x1,7 | 1 | Tesoro, Tienda |
| **Corazón de cristal** | Vida extra | +1 corazón máx., +2 cura (½) | 1 | Jefe, Tienda |
| **Café de alquimista** | Ni pestañeas | +0,6 cadencia, +15 velocidad | 1 | Tesoro, Tienda |
| **Seta gigante** | Todo crece | +1 corazón máx., +2 cura (½), +0,5 daño, -10 velocidad, tamaño x1,3 | 2 | Tesoro, Jefe |
| **Elixir de vida** | Cura total | +1 corazón máx., +24 cura (½) | 2 | Jefe, Tienda |
| **Lágrima de sirena** | Lágrimas veloces | +80 vel. lágrima, +80 alcance | 1 | Tesoro, Tienda |
| **Diente de león** | Pide un deseo | +2 suerte | 1 | Tesoro, Tienda, Secreta |
| **Cuarzo rosa** | Golpes con cariño | +2 cura (½), daño x1,2 | 2 | Tesoro |
| **Fuelle de forja** | Aviva el fuego | +0,5 cadencia, +30 vel. lágrima | 1 | Tesoro, Tienda |
| **Urna funeraria** | Cenizas de un maestro | +1 corazón máx., +2 cura (½), +0,5 suerte | 1 | Tesoro, Secreta |
| **Crisol agrietado** | Funde con más fuerza | daño x1,3, -0,25 cadencia | 3 | Tesoro, Jefe |

## Defensa y utilidad (14)

| Objeto | Frase | Efecto | Calidad | Sale en |
|---|---|---|---|---|
| **Amuleto de ámbar** | A veces te protege | 15 % (+2 % por suerte) de bloquear un golpe | 2 | Tesoro, Tienda, Secreta |
| **Corona de espinas** | Duele devolverlo | al recibir daño lanzas 8 lágrimas alrededor | 2 | Tesoro, Jefe |
| **Vial de sanguijuelas** | Matar te cura | 8 % de curar medio corazón al matar | 3 | Tesoro, Secreta |
| **Monedero de cuero** | ¡Dinero! | +0,5 suerte, +12 monedas | 1 | Tesoro, Secreta |
| **Bolsa de pólvora** | +5 bombas más grandes | +5 bombas, bombas más grandes | 1 | Tesoro, Tienda |
| **Llavero de bronce** | +3 llaves | +3 llaves | 1 | Tesoro, Tienda |
| **Lupa de alquimista** | Ves toda la planta | revela el mapa de cada planta | 1 | Tesoro, Tienda, Secreta |
| **Cuerno de la abundancia** | Más botín | +0,5 suerte, más recompensas al limpiar salas | 2 | Tesoro, Secreta |
| **Pluma de fénix** | Una segunda vida | la primera vez que mueres, renaces con 1 corazón | 4 | Jefe, Secreta |
| **Bolsa sin fondo** | De todo un poco | +0,5 suerte, +5 monedas, +2 bombas, +2 llaves | 1 | Tesoro, Tienda |
| **Calavera de alquimista** | Recuerda cada pasillo | +1 suerte, revela el mapa de cada planta | 2 | Tesoro, Secreta |
| **Faltriquera de vidrio** | Dos frascos mejor que uno | llevas 2 reactivos en vez de 1 | 1 | Tesoro, Tienda |
| **Tabla de afinidades** | Cada frasco tiene su casilla | identifica todos los reactivos de la partida | 1 | Tesoro, Tienda, Secreta |
| **Matraz de doble fondo** | Lo bueno y lo malo, por dos | los reactivos hacen el doble de efecto (también los malos) | 2 | Tesoro, Secreta |

## Familiares (2)

| Objeto | Frase | Efecto | Calidad | Sale en |
|---|---|---|---|---|
| **Gota viva** | Te protege girando | familiar que gira y bloquea balas | 2 | Tesoro, Jefe |
| **Homúnculo de bolsillo** | Un amigo que dispara | familiar que dispara contigo | 3 | Tesoro, Secreta |

## Objetos activos (12)

| Objeto | Qué hace | Carga (salas) | Sale en |
|---|---|---|---|
| **Frasco de fuego** | 25 de daño y quemadura a todos los enemigos de la sala | 3 | Tesoro, Tienda |
| **Reloj de arena** | Ralentiza a todos los enemigos 6 s | 3 | Tesoro, Tienda |
| **Libro de transmutación** | Cambia los objetos de los pedestales de la sala por otros | 6 | Tesoro, Secreta |
| **Piedra filosofal menor** | Cura un corazón entero | 4 | Tesoro, Tienda |
| **Saco de pólvora** | Suelta una bomba gratis a tus pies | 2 | Tesoro, Tienda |
| **Escudo de vidrio** | Invulnerable 5 s | 3 | Tesoro, Jefe |
| **Lágrima de dragón** | 8 lágrimas dobles en todas direcciones, con tus efectos | 2 | Tesoro, Jefe |
| **Brújula de azufre** | Revela el mapa de la planta, sala secreta incluida | 3 | Tesoro, Tienda, Secreta |
| **Campana de bronce** | Confunde y ralentiza a todos los enemigos 4 s | 3 | Tesoro, Tienda |
| **Espejo de plata** | Convierte las balas enemigas en vuelo en lágrimas tuyas dirigidas a los enemigos | 4 | Tesoro, Jefe, Secreta |
| **Bolsa de la suerte** | Da entre 3 y 7 monedas | 5 | Tesoro, Tienda |
| **Soplo de ceniza** | Confunde y frena a la mitad a los enemigos a menos de 200 px durante 3,5 s | 2 | Tesoro, Tienda, Secreta |

## Reactivos (12)

Frascos de un solo uso que se beben con **Q** (LB en el mando). Salen en las recompensas de las salas y los cofres (poco), en la tienda (4 monedas) y en la sala secreta. Se lleva uno (dos con la Faltriquera de vidrio) y, con el cupo lleno, no se puede coger otro.
Aparecen **sin identificar**: cada partida reparte por semilla un color y una marca a cada reactivo, y solo se sabe qué es al beberlo (o con la Tabla de afinidades). La pausa muestra los frascos de la partida y la galería los bebidos alguna vez.

| Reactivo | Qué hace |
|---|---|
| **Tintura de sangre** | Cura un corazón |
| **Agua de cartógrafo** | Revela el mapa de la planta, sala secreta incluida |
| **Pólvora líquida** | Suelta una bomba encendida a tus pies |
| **Vidrio fundido** | Invulnerable 4 s |
| **Esencia de retorno** | Te lleva a la sala inicial de la planta |
| **Bálsamo de oro** | Cada 3 monedas curan medio corazón hasta llenar la vida |
| **Furia destilada** | Daño x1,5 hasta salir de la sala |
| **Vapor helado** | Frena mucho a todos los enemigos de la sala 5 s |
| **Aceite de llamarada** | 15 de daño y quemadura a todos los enemigos de la sala |
| **Purgante amargo** (malo) | Quita medio corazón (nunca el último) |
| **Ácido voraz** (malo) | Disuelve la mitad de tus monedas |
| **Lastre de plomo** (malo) | Te mueves más lento hasta salir de la sala |

## Sinergias (18)

| Sinergia | Requiere | Bonus |
|---|---|---|
| **Napalm** | Aceite de lámpara + Pólvora húmeda | +1 daño |
| **Flecha guiada** | Imán de magnetita + Aguja de plata | daño x1,25 |
| **Caleidoscopio** | Prisma roto + Tres retortas | +0,5 cadencia |
| **Tormenta helada** | Escarcha de nitro + Bobina de cobre | +0,5 daño |
| **Rebote eterno** | Resina elástica + Bumerán de hueso | +120 alcance |
| **Mirada de Argos** | Lentes gemelas + Tres retortas | cadencia x1,3, +1 lágrimas extra |
| **Fuego verde** | Aceite de lámpara + Belladona | +0,5 daño |
| **Corazón de dragón** | Corazón de piedra + Sangre de dragón | +1 corazón máx., +0,5 daño, +20 velocidad |
| **Lluvia de estrellas** | Cola de cometa + Lentes gemelas | +0,5 daño, +40 vel. lágrima |
| **Campo minado** | Semillas de cardo + Pólvora húmeda | +1 daño, +0,3 cadencia |
| **Fiebre del oro** | Pan de oro + Monedero de cuero | +2 suerte |
| **Vampiro** | Diente de murciélago + Vial de sanguijuelas | +1 corazón máx., +0,5 daño |
| **Sistema solar** | Anillo de Saturno + Gota viva | daño x1,25, +60 alcance |
| **Visión total** | Ojo en la nuca + Rosa de los vientos | +0,6 cadencia |
| **Pinball** | Canica de mercurio + Resina elástica | daño x1,2 |
| **Forja viva** | Brasa eterna + Fuelle de forja | +1 daño, +0,4 cadencia |
| **Rito funerario** | Urna funeraria + Mortaja del maestro | +1 corazón máx., +1 suerte |
| **Fundición** | Crisol agrietado + Mortero y mazo | +0,5 daño, daño x1,2 |
