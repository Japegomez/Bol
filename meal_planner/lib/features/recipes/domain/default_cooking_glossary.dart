import 'package:meal_planner/features/recipes/domain/cooking_glossary_entry.dart';

/// Default glossary entries keyed by locale language code.
/// Spanish is the canonical set; other locales provide translated defaults.
const defaultCookingGlossaryByLocale = <String, List<CookingGlossaryEntry>>{
  'es': _defaultEs,
  'en': _defaultEn,
  'it': _defaultIt,
};

List<CookingGlossaryEntry> defaultGlossaryForLocale(String languageCode) {
  return defaultCookingGlossaryByLocale[languageCode] ??
      defaultCookingGlossaryByLocale['es']!;
}

/// Backward-compatible export (Spanish defaults).
const defaultCookingGlossaryEntries = _defaultEs;

const _defaultEs = <CookingGlossaryEntry>[
  CookingGlossaryEntry(
    term: 'Acidez',
    definition:
        'Elemento gustativo aportado por cítricos, vinagres, vino o '
        'fermentados que equilibra la grasa, realza otros sabores y aporta '
        'frescura a un plato.',
  ),
  CookingGlossaryEntry(
    term: 'Ahumar',
    definition:
        'Exponer alimentos al humo, generalmente de madera, para conservarlos '
        'y darles un sabor característico.',
  ),
  CookingGlossaryEntry(
    term: 'Al baño maría',
    definition:
        'Cocinar alimentos colocando el recipiente dentro de otro con agua '
        'caliente o hirviendo, controlando la temperatura.',
  ),
  CookingGlossaryEntry(
    term: 'Al dente',
    definition:
        'Punto de cocción en el que la pasta o arroz están cocidos pero firmes '
        'al morder.',
  ),
  CookingGlossaryEntry(
    term: 'Almidón',
    definition:
        'Hidrato de carbono presente en cereales, patatas y legumbres que '
        'absorbe líquido con el calor y actúa como espesante natural.',
  ),
  CookingGlossaryEntry(
    term: 'Atemperar',
    definition:
        'Llevar un ingrediente (carne, mantequilla, huevo o chocolate) a '
        'temperatura ambiente o a una curva térmica controlada antes de '
        'cocinarlo o trabajarlo.',
  ),
  CookingGlossaryEntry(
    term: 'Bastones',
    definition:
        'Corte rectangular en tiras gruesas de unos 6 mm de grosor, base de '
        'las patatas fritas clásicas y crudités.',
  ),
  CookingGlossaryEntry(
    term: 'Batch cooking',
    definition:
        'Organización culinaria consistente en cocinar varias bases o platos '
        'en una sola sesión para combinarlos durante la semana y ahorrar '
        'tiempo.',
  ),
  CookingGlossaryEntry(
    term: 'Batir a punto de nieve',
    definition:
        'Montar claras de huevo hasta que formen picos firmes y se mantengan.',
  ),
  CookingGlossaryEntry(
    term: 'Bechamel',
    definition:
        'Salsa madre elaborada con un roux blanco (mantequilla y harina) y '
        'leche, aromatizada tradicionalmente con sal, pimienta y nuez moscada.',
  ),
  CookingGlossaryEntry(
    term: 'Blanquear',
    definition:
        'Hervir brevemente alimentos y enfriarlos rápidamente en agua con hielo '
        'para conservar su color y textura.',
  ),
  CookingGlossaryEntry(
    term: 'Bouquet garni',
    definition:
        'Ramillete de hierbas aromáticas (normalmente laurel, tomillo y '
        'perejil) atado o envuelto en gasa para perfumar caldos y guisos y '
        'retirarlo fácilmente al final.',
  ),
  CookingGlossaryEntry(
    term: 'Brasear',
    definition:
        'Cocinar a fuego lento con poco líquido en una olla tapada hasta que '
        'el alimento quede tierno.',
  ),
  CookingGlossaryEntry(
    term: 'Bridar',
    definition:
        'Atar una pieza de carne o ave con hilo de cocina para que mantenga su '
        'forma y se cocine de manera uniforme.',
  ),
  CookingGlossaryEntry(
    term: 'Brunoise',
    definition: 'Corte en dados muy pequeños y uniformes, típico en verduras.',
  ),
  CookingGlossaryEntry(
    term: 'Cadena de frío',
    definition:
        'Mantenimiento continuo de alimentos refrigerados o congelados a '
        'temperaturas seguras desde su compra hasta su preparación para evitar '
        'la proliferación bacteriana.',
  ),
  CookingGlossaryEntry(
    term: 'Caldo corto',
    definition:
        'Líquido aromático de agua, verduras, hierbas y un medio ácido (vino o '
        'vinagre) empleado para escalfar pescados y mariscos.',
  ),
  CookingGlossaryEntry(
    term: 'Calor residual',
    definition:
        'Calor que retiene un alimento tras retirarlo del fuego u horno y que '
        'continúa cocinando su interior durante el reposo.',
  ),
  CookingGlossaryEntry(
    term: 'Caramelizar',
    definition:
        'Calentar azúcar o alimentos hasta que adquieran color ámbar y un '
        'sabor más intenso.',
  ),
  CookingGlossaryEntry(
    term: 'Chascar',
    definition:
        'Romper o desgarrar un ingrediente (especialmente patatas) al final '
        'del corte con el cuchillo para que libere almidón y espese el guiso.',
  ),
  CookingGlossaryEntry(
    term: 'Chiffonade',
    definition:
        'Corte en tiras muy finas de hojas verdes o hierbas aromáticas '
        '(albahaca, espinaca, lechuga) enrolladas antes de cortarlas.',
  ),
  CookingGlossaryEntry(
    term: 'Choque térmico',
    definition:
        'Enfriamiento brusco de un alimento en agua con hielo tras hervirlo '
        'para cortar la cocción, fijar el color verde o facilitar el pelado.',
  ),
  CookingGlossaryEntry(
    term: 'Cincelar',
    definition:
        'Hacer cortes superficiales en piel de pescado, carne o masa de pan '
        'para facilitar la cocción, dejar salir el vapor o dar forma.',
  ),
  CookingGlossaryEntry(
    term: 'Clarificar',
    definition:
        'Hacer un líquido (como caldo o mantequilla) transparente eliminando '
        'sus impurezas.',
  ),
  CookingGlossaryEntry(
    term: 'Cocción a baja temperatura',
    definition:
        'Cocinado prolongado entre 50 °C y 85 °C que consigue texturas muy '
        'tiernas y jugosas con una mínima pérdida de humedad.',
  ),
  CookingGlossaryEntry(
    term: 'Cocinar al vapor',
    definition:
        'Cocinar alimentos suspendidos sobre agua hirviendo sin contacto '
        'directo con el líquido.',
  ),
  CookingGlossaryEntry(
    term: 'Concassé',
    definition:
        'Técnica de escaldar, pelar, despepitado y picado en dados pequeños, '
        'aplicada habitualmente al tomate.',
  ),
  CookingGlossaryEntry(
    term: 'Confitar',
    definition:
        'Cocinar un alimento a baja temperatura en grasa o aceite durante '
        'mucho tiempo para conservarlo.',
  ),
  CookingGlossaryEntry(
    term: 'Contaminación cruzada',
    definition:
        'Transferencia accidental de bacterias o alérgenos de un alimento '
        '(sobre todo crudo) a otro a través de tablas, cuchillos, manos o '
        'superficies.',
  ),
  CookingGlossaryEntry(
    term: 'Cuchillo cebollero',
    definition:
        'Cuchillo multiusos de hoja ancha (18-22 cm), también llamado cuchillo '
        'de chef, diseñado para picar, cortar y trocear la mayoría de '
        'ingredientes.',
  ),
  CookingGlossaryEntry(
    term: 'Curar',
    definition:
        'Conservar y transformar un alimento mediante sal, azúcar, aire o '
        'humo, reduciendo su humedad y concentrando su sabor.',
  ),
  CookingGlossaryEntry(
    term: 'Dashi',
    definition:
        'Caldo base de la cocina japonesa elaborado rápidamente con alga kombu '
        'y copos de bonito seco o setas shiitake, muy rico en umami.',
  ),
  CookingGlossaryEntry(
    term: 'Deglasar',
    definition:
        'Disolver los restos caramelizados del fondo de una sartén con líquido '
        'caliente (vino, caldo, etc.).',
  ),
  CookingGlossaryEntry(
    term: 'Desalar',
    definition:
        'Sumergir un alimento en salazón (como bacalao) en agua fría con '
        'cambios periódicos para retirar el exceso de sal antes de cocinarlo.',
  ),
  CookingGlossaryEntry(
    term: 'Desespumar',
    definition:
        'Retirar con una espumadera o cucharón la espuma, impurezas y exceso '
        'de grasa de la superficie de caldos, guisos o mermeladas.',
  ),
  CookingGlossaryEntry(term: 'Desglasar', definition: 'Sinónimo de deglasar.'),
  CookingGlossaryEntry(
    term: 'Deshuesar',
    definition:
        'Retirar los huesos de carnes o aves, o el hueso de frutas, manteniendo '
        'la pieza lo más entera posible.',
  ),
  CookingGlossaryEntry(
    term: 'Empanar',
    definition:
        'Cubrir un alimento con harina, huevo batido y pan rallado (o panko) '
        'antes de freírlo u hornearlo para crear una capa crujiente.',
  ),
  CookingGlossaryEntry(
    term: 'Emulsión',
    definition:
        'Mezcla estable o temporal de dos líquidos que normalmente no se '
        'combinan (grasa y agua), como la mayonesa o una vinagreta.',
  ),
  CookingGlossaryEntry(
    term: 'Emulsionar',
    definition:
        'Mezclar dos líquidos que normalmente no se combinan (como aceite y '
        'vinagre) hasta formar una mezcla homogénea.',
  ),
  CookingGlossaryEntry(
    term: 'Enharinar',
    definition:
        'Cubrir ligeramente un alimento con harina para evitar que se pegue, '
        'protegerlo al freír o ayudar a espesar la salsa del guiso.',
  ),
  CookingGlossaryEntry(
    term: 'Escabeche',
    definition:
        'Preparación y método de conservación a base de aceite, vinagre, '
        'laurel, pimienta y especias, tradicional en pescados, aves y verduras.',
  ),
  CookingGlossaryEntry(
    term: 'Escaldar',
    definition:
        'Sumergir brevemente un alimento en agua hirviendo para facilitar su '
        'pelado (como tomates o almendras) o suavizar su textura.',
  ),
  CookingGlossaryEntry(
    term: 'Escalfar',
    definition:
        'Cocinar alimentos en líquido a temperatura justo por debajo del '
        'punto de ebullición.',
  ),
  CookingGlossaryEntry(
    term: 'Estofar',
    definition:
        'Cocinar alimentos a fuego lento en poco líquido, generalmente en '
        'cazuela tapada.',
  ),
  CookingGlossaryEntry(
    term: 'Fermentación láctica',
    definition:
        'Fermentación en salmuera mediante bacterias lácticas que generan '
        'ácido láctico, conservando verduras (como chucrut o kimchi) y '
        'aportando sabor ácido complejo.',
  ),
  CookingGlossaryEntry(
    term: 'Fermentar',
    definition:
        'Transformar alimentos mediante levaduras o bacterias beneficiosas que '
        'desarrollan sabor, acidez, gas o conservación (pan, yogur, encurtidos).',
  ),
  CookingGlossaryEntry(
    term: 'Flambear',
    definition:
        'Rociar un alimento con alcohol y encenderlo brevemente para aportar '
        'sabor sin añadir mucho líquido.',
  ),
  CookingGlossaryEntry(
    term: 'Fondo',
    definition:
        'Caldo base aromático obtenido al cocer lentamente huesos, espinas o '
        'verduras con hierbas; sirve de base para salsas, arroces y guisos.',
  ),
  CookingGlossaryEntry(
    term: 'Fondo de despensa',
    definition:
        'Conjunto de ingredientes básicos y duraderos (aceite, legumbres, '
        'arroz, pasta, conservas, especias) que permiten improvisar comidas '
        'completas en cualquier momento.',
  ),
  CookingGlossaryEntry(
    term: 'Fumet',
    definition:
        'Fondo ligero y muy aromático elaborado con espinas y cabezas de '
        'pescado blanco, verduras y vino blanco, de cocción corta (20-30 min).',
  ),
  CookingGlossaryEntry(
    term: 'Ganache',
    definition:
        'Emulsión suave de chocolate y nata caliente usada en repostería como '
        'relleno, cobertura brillante o base de trufas.',
  ),
  CookingGlossaryEntry(
    term: 'Gelatinización',
    definition:
        'Proceso mediante el cual los gránulos de almidón absorben líquido '
        'caliente, se hinchan y espesan salsas, cremas o arroces.',
  ),
  CookingGlossaryEntry(
    term: 'Glasear',
    definition:
        'Cubrir un alimento con una capa brillante, dulce o salada, mediante '
        'cocción o baño.',
  ),
  CookingGlossaryEntry(
    term: 'Gluten',
    definition:
        'Red proteica que se forma al hidratar y amasar harinas de trigo y '
        'cereales afines, responsable de la elasticidad y estructura del pan.',
  ),
  CookingGlossaryEntry(
    term: 'Gratinar',
    definition:
        'Cocinar en el horno con calor superior intenso hasta formar una capa '
        'dorada y crujiente.',
  ),
  CookingGlossaryEntry(
    term: 'Hidratación (panadería)',
    definition:
        'Porcentaje de agua respecto al peso total de harina en una masa; a '
        'mayor hidratación, miga más aireada y jugosa, pero masa más pegajosa.',
  ),
  CookingGlossaryEntry(
    term: 'Infusionar',
    definition:
        'Extraer aromas y sabores de hierbas, especias, té o piel de cítricos '
        'dejándolos reposar en un líquido caliente o frío.',
  ),
  CookingGlossaryEntry(
    term: 'Juliana',
    definition: 'Corte en tiras finas y alargadas, como palitos.',
  ),
  CookingGlossaryEntry(
    term: 'Ligar',
    definition:
        'Espesar o dar cohesión a una salsa, crema o guiso usando almidón, '
        'roux, yema de huevo, nata o reducción.',
  ),
  CookingGlossaryEntry(
    term: 'Macedonia',
    definition:
        'Corte en dados medianos y uniformes (unos 5 mm), mayor que la '
        'brunoise, habitual en verduras y frutas.',
  ),
  CookingGlossaryEntry(
    term: 'Macerar',
    definition:
        'Dejar frutas u otros alimentos en azúcar, alcohol, vinagre o especias '
        'para ablandarlos y potenciar su aroma.',
  ),
  CookingGlossaryEntry(
    term: 'Majar',
    definition:
        'Machacar ingredientes (ajo, especias, frutos secos, pan frito) en un '
        'mortero hasta formar una pasta aromática para enriquecer guisos.',
  ),
  CookingGlossaryEntry(
    term: 'Mandolina',
    definition:
        'Utensilio de cocina con cuchilla ajustable que corta láminas, rodajas '
        'o tiras muy finas y perfectamente uniformes.',
  ),
  CookingGlossaryEntry(
    term: 'Marinar',
    definition:
        'Dejar alimentos en un adobo (aceite, ácido, especias) para '
        'ablandarlos y darles sabor.',
  ),
  CookingGlossaryEntry(
    term: 'Masa madre',
    definition:
        'Cultivo vivo de harina y agua fermentado con levaduras y bacterias '
        'silvestres que leuda el pan de forma natural y mejora su sabor y '
        'conservación.',
  ),
  CookingGlossaryEntry(
    term: 'Mirepoix',
    definition:
        'Mezcla aromática base de verduras picadas (tradicionalmente cebolla, '
        'zanahoria y apio) utilizada como fondo de caldos, salsas y guisos.',
  ),
  CookingGlossaryEntry(
    term: 'Mise en place',
    definition:
        'Expresión francesa ("puesto en su lugar") que consiste en pesar, '
        'lavar, cortar y preparar todos los ingredientes y utensilios antes de '
        'empezar a cocinar.',
  ),
  CookingGlossaryEntry(
    term: 'Napar',
    definition:
        'Cubrir uniformemente un alimento con una salsa o crema espesa; '
        'también indica el punto en que la salsa recubre el dorso de una '
        'cuchara sin escurrirse.',
  ),
  CookingGlossaryEntry(
    term: 'Paisana',
    definition:
        'Corte de verduras en láminas finas (1-2 mm) de forma cuadrada, '
        'triangular o redonda, ideal para sopas y guarniciones.',
  ),
  CookingGlossaryEntry(
    term: 'Pardeamiento enzimático',
    definition:
        'Oscurecimiento natural de frutas y verduras cortadas (manzana, '
        'aguacate, alcachofa) al oxidarse con el aire; se frena con ácido '
        '(limón) o frío.',
  ),
  CookingGlossaryEntry(
    term: 'Pizca',
    definition:
        'Medida orientativa equivalente a la pequeña cantidad de sal o especia '
        'que se toma entre los dedos pulgar e índice (aprox. 0,3-0,5 g).',
  ),
  CookingGlossaryEntry(
    term: 'Pochar',
    definition:
        'Cocinar en líquido a fuego muy suave, sin que hierva con fuerza.',
  ),
  CookingGlossaryEntry(
    term: 'Punto de hebra',
    definition:
        'Punto del almíbar (106-112 °C) en el que una gota entre dos dedos '
        'forma un hilo fino al separarlos; muy usado en repostería.',
  ),
  CookingGlossaryEntry(
    term: 'Punto de humo',
    definition:
        'Temperatura a la que un aceite o grasa empieza a descomponerse y '
        'humear, generando sabores amargos y compuestos no deseables.',
  ),
  CookingGlossaryEntry(
    term: 'Punto de la carne',
    definition:
        'Grado de cocción interna de la carne (azul, poco hecha, al punto, '
        'hecha o muy hecha), medible con precisión con termómetro de sonda.',
  ),
  CookingGlossaryEntry(
    term: 'Punto de letra',
    definition:
        'Punto de batido de huevos y azúcar en el que la crema blanquecina cae '
        'de las varillas formando un trazo visible durante unos segundos.',
  ),
  CookingGlossaryEntry(
    term: 'Reacción de Maillard',
    definition:
        'Reacción química entre proteínas y azúcares a partir de ~140 °C que '
        'dora la superficie de carnes, pan y verduras asadas, creando aromas '
        'tostados complejos.',
  ),
  CookingGlossaryEntry(
    term: 'Reducir',
    definition: 'Hervir un líquido para evaporar agua y concentrar sabores.',
  ),
  CookingGlossaryEntry(
    term: 'Rehogar',
    definition:
        'Cocinar a fuego medio con un poco de grasa, removiendo, hasta que '
        'el alimento esté dorado o tierno.',
  ),
  CookingGlossaryEntry(
    term: 'Reposo de la carne',
    definition:
        'Esperar unos minutos tras asar o planchar una pieza de carne antes de '
        'cortarla para que sus jugos se redistribuyan y quede más tierna.',
  ),
  CookingGlossaryEntry(
    term: 'Roux',
    definition:
        'Mezcla cocinada a partes iguales de grasa (mantequilla o aceite) y '
        'harina usada para espesar salsas; puede ser blanco, rubio u oscuro '
        'según el tiempo de tostado.',
  ),
  CookingGlossaryEntry(
    term: 'Salmuera',
    definition:
        'Solución de agua y sal (a veces con azúcar y especias) usada para '
        'conservar alimentos o mantener carnes y aves más jugosas al cocinarlas.',
  ),
  CookingGlossaryEntry(
    term: 'Saltear',
    definition:
        'Cocinar a fuego alto con poco aceite, moviendo constantemente.',
  ),
  CookingGlossaryEntry(
    term: 'Sellar',
    definition:
        'Dorar rápidamente la superficie de una carne o pescado a fuego muy '
        'alto para generar costra y sabor antes de terminar la cocción.',
  ),
  CookingGlossaryEntry(
    term: 'Sofreír',
    definition:
        'Cocinar a fuego medio-bajo con aceite hasta que los ingredientes '
        'estén tiernos y aromáticos.',
  ),
  CookingGlossaryEntry(
    term: 'Sofrito',
    definition:
        'Base aromática de la cocina mediterránea cocinada lentamente con '
        'aceite y hortalizas como cebolla, ajo, pimiento y tomate.',
  ),
  CookingGlossaryEntry(
    term: 'Tamizar',
    definition:
        'Pasar ingredientes secos (harina, cacao, azúcar glas) por un colador '
        'fino para eliminar grumos y airearlos.',
  ),
  CookingGlossaryEntry(
    term: 'Temperatura de seguridad alimentaria',
    definition:
        'Franja de riesgo entre 5 °C y 60 °C en la que proliferan bacterias; '
        'conviene refrigerar por debajo de 4 °C y cocinar aves y carnes '
        'picadas al menos a 74 °C.',
  ),
  CookingGlossaryEntry(
    term: 'Termómetro de sonda',
    definition:
        'Instrumento que mide la temperatura interna exacta de carnes, panes, '
        'aceites o almíbares para clavar el punto de cocción.',
  ),
  CookingGlossaryEntry(
    term: 'Termorregular',
    definition:
        'Mantener alimentos a una temperatura constante y precisa, a menudo '
        'con baño maría o circulador.',
  ),
  CookingGlossaryEntry(
    term: 'Trinchar',
    definition:
        'Cortar en porciones limpias carnes asadas o aves siguiendo la '
        'dirección adecuada de las fibras.',
  ),
  CookingGlossaryEntry(
    term: 'Umami',
    definition:
        'Quinto sabor básico, sabroso y profundo, presente de forma natural en '
        'tomates maduros, quesos curados, setas, salsa de soja, anchoas y '
        'caldos concentrados.',
  ),
  CookingGlossaryEntry(
    term: 'Wok',
    definition:
        'Sartén profunda y cóncava de origen asiático que concentra calor '
        'intenso en la base, ideal para salteados rápidos a fuego fuerte.',
  ),
];

const _defaultEn = <CookingGlossaryEntry>[
  CookingGlossaryEntry(
    term: 'Acidity',
    definition:
        'Bright, tangy taste from citrus, vinegar, wine, or ferments that '
        'balances richness, lifts other flavors, and freshens a dish.',
  ),
  CookingGlossaryEntry(
    term: 'Al dente',
    definition:
        'Doneness where pasta or rice is cooked but still firm to the bite.',
  ),
  CookingGlossaryEntry(
    term: 'Bain-marie',
    definition:
        'Cook food in a container placed inside another with hot or boiling '
        'water to control temperature.',
  ),
  CookingGlossaryEntry(
    term: 'Batch cooking',
    definition:
        'Meal prep strategy where multiple bases or dishes are cooked in one '
        'session to mix and match throughout the week.',
  ),
  CookingGlossaryEntry(
    term: 'Batonnet',
    definition:
        'Rectangular stick cut about 6 mm thick, used for classic fries and '
        'vegetable crudités.',
  ),
  CookingGlossaryEntry(
    term: 'Béchamel',
    definition:
        'Classic mother sauce made from a white roux (butter and flour) and '
        'milk, traditionally seasoned with salt, pepper, and nutmeg.',
  ),
  CookingGlossaryEntry(
    term: 'Bind',
    definition:
        'Thicken or bring cohesion to a sauce, soup, or stew using starch, '
        'roux, egg yolk, cream, or reduction.',
  ),
  CookingGlossaryEntry(
    term: 'Blanch',
    definition:
        'Briefly boil food and quickly cool it in ice water to preserve '
        'color and texture.',
  ),
  CookingGlossaryEntry(
    term: 'Bouquet garni',
    definition:
        'Bundle of aromatic herbs (typically bay leaf, thyme, and parsley) '
        'tied together or wrapped in cheesecloth to flavor stocks and stews.',
  ),
  CookingGlossaryEntry(
    term: 'Braise',
    definition:
        'Cook slowly with a little liquid in a covered pot until tender.',
  ),
  CookingGlossaryEntry(
    term: 'Bread (coat)',
    definition:
        'Coat food in flour, beaten egg, and breadcrumbs (or panko) before '
        'frying or baking to create a crisp crust.',
  ),
  CookingGlossaryEntry(
    term: 'Brine',
    definition:
        'Salt-water solution (often with sugar and aromatics) used to preserve '
        'foods or keep meats and poultry juicier during cooking.',
  ),
  CookingGlossaryEntry(
    term: 'Brunoise',
    definition: 'Very small, uniform dice cut, typical for vegetables.',
  ),
  CookingGlossaryEntry(
    term: 'Caramelize',
    definition:
        'Heat sugar or food until it turns amber and develops deeper flavor.',
  ),
  CookingGlossaryEntry(
    term: 'Carryover cooking',
    definition:
        'Residual heat retained by food after leaving the stove or oven that '
        'continues cooking its interior while resting.',
  ),
  CookingGlossaryEntry(
    term: 'Carve',
    definition:
        'Slice roasted meats or poultry into clean portions following the '
        'proper direction of the muscle fibers.',
  ),
  CookingGlossaryEntry(
    term: 'Chef\'s knife',
    definition:
        'All-purpose wide-bladed knife (18-22 cm) designed for chopping, '
        'slicing, and dicing most everyday ingredients.',
  ),
  CookingGlossaryEntry(
    term: 'Chiffonade',
    definition:
        'Fine ribbon cut made by stacking and rolling leafy greens or herbs '
        '(basil, spinach) before thinly slicing.',
  ),
  CookingGlossaryEntry(
    term: 'Clarify',
    definition:
        'Make a liquid (such as stock or butter) clear by removing impurities.',
  ),
  CookingGlossaryEntry(
    term: 'Cold chain',
    definition:
        'Uninterrupted temperature control of chilled or frozen foods from '
        'purchase to cooking to prevent bacterial growth.',
  ),
  CookingGlossaryEntry(
    term: 'Concassé',
    definition:
        'Technique of blanching, peeling, seeding, and finely dicing, most '
        'commonly applied to tomatoes.',
  ),
  CookingGlossaryEntry(
    term: 'Confit',
    definition:
        'Cook food at low temperature in fat or oil for a long time to '
        'preserve it.',
  ),
  CookingGlossaryEntry(
    term: 'Court-bouillon',
    definition:
        'Aromatic poaching liquid made with water, vegetables, herbs, and an '
        'acid (wine or vinegar), used for fish and shellfish.',
  ),
  CookingGlossaryEntry(
    term: 'Crack-cut (chascar)',
    definition:
        'Snap or break off the end of a knife cut (especially in potatoes) so '
        'they release extra starch and naturally thicken stews.',
  ),
  CookingGlossaryEntry(
    term: 'Cross-contamination',
    definition:
        'Accidental transfer of bacteria or allergens from one food '
        '(especially raw) to another via boards, knives, hands, or surfaces.',
  ),
  CookingGlossaryEntry(
    term: 'Crush (mortar)',
    definition:
        'Pound ingredients such as garlic, spices, nuts, or fried bread in a '
        'mortar into a flavorful paste for stews and sauces.',
  ),
  CookingGlossaryEntry(
    term: 'Cure',
    definition:
        'Preserve and season food using salt, sugar, air, or smoke, drawing '
        'out moisture and concentrating flavor.',
  ),
  CookingGlossaryEntry(
    term: 'Dashi',
    definition:
        'Foundational Japanese stock steeped quickly from kombu kelp and '
        'bonito flakes or shiitake mushrooms, rich in umami.',
  ),
  CookingGlossaryEntry(
    term: 'Debone',
    definition:
        'Remove bones from meat or poultry, or pits from fruit, while keeping '
        'the piece as intact as possible.',
  ),
  CookingGlossaryEntry(
    term: 'Deglaze',
    definition:
        'Dissolve caramelized bits from the bottom of a pan with hot liquid '
        '(wine, stock, etc.).',
  ),
  CookingGlossaryEntry(
    term: 'Desalt',
    definition:
        'Soak salt-cured foods (such as salt cod) in cold water with periodic '
        'changes to remove excess salt before cooking.',
  ),
  CookingGlossaryEntry(
    term: 'Dredge',
    definition:
        'Lightly coat food in flour to prevent sticking, help browning, or '
        'thicken a pan sauce.',
  ),
  CookingGlossaryEntry(
    term: 'Emulsify',
    definition:
        'Combine two liquids that normally do not mix (like oil and vinegar) '
        'into a homogeneous mixture.',
  ),
  CookingGlossaryEntry(
    term: 'Emulsion',
    definition:
        'Stable or temporary mixture of two immiscible liquids (fat and '
        'water), such as mayonnaise or vinaigrette.',
  ),
  CookingGlossaryEntry(
    term: 'Enzymatic browning',
    definition:
        'Natural darkening of cut fruits and vegetables (apples, avocados, '
        'artichokes) exposed to air; slowed by acid (lemon) or cold.',
  ),
  CookingGlossaryEntry(
    term: 'Escabeche',
    definition:
        'Traditional Iberian marinade and preservation method made with oil, '
        'vinegar, bay leaf, peppercorns, and spices for fish, poultry, or '
        'vegetables.',
  ),
  CookingGlossaryEntry(
    term: 'Ferment',
    definition:
        'Transform foods using beneficial yeasts or bacteria that build '
        'flavor, acidity, leavening, or shelf life (bread, yogurt, pickles).',
  ),
  CookingGlossaryEntry(
    term: 'Flambé',
    definition:
        'Pour alcohol over food and briefly ignite it to add flavor without '
        'much extra liquid.',
  ),
  CookingGlossaryEntry(
    term: 'Food safety temperature',
    definition:
        'Danger zone between 5 °C and 60 °C where bacteria multiply rapidly; '
        'keep chilled foods below 4 °C and cook poultry/ground meat to at '
        'least 74 °C.',
  ),
  CookingGlossaryEntry(
    term: 'Fumet',
    definition:
        'Light, aromatic fish stock simmered briefly (20-30 min) from white '
        'fish bones, vegetables, and white wine.',
  ),
  CookingGlossaryEntry(
    term: 'Ganache',
    definition:
        'Smooth emulsion of chocolate and hot cream used for fillings, glossy '
        'glazes, or truffles.',
  ),
  CookingGlossaryEntry(
    term: 'Gelatinization',
    definition:
        'Process where starch granules absorb hot liquid, swell, and thicken '
        'sauces, custards, or risottos.',
  ),
  CookingGlossaryEntry(
    term: 'Glaze',
    definition:
        'Cover food with a shiny sweet or savory coating by cooking or '
        'basting.',
  ),
  CookingGlossaryEntry(
    term: 'Gluten',
    definition:
        'Protein network formed when wheat and related flours are hydrated '
        'and kneaded, giving dough elasticity and bread its structure.',
  ),
  CookingGlossaryEntry(
    term: 'Gratin',
    definition: 'Bake with intense top heat until a golden, crisp layer forms.',
  ),
  CookingGlossaryEntry(
    term: 'Hydration (baking)',
    definition:
        'Ratio of water weight to total flour weight in a dough; higher '
        'hydration yields a more open, moist crumb but stickier handling.',
  ),
  CookingGlossaryEntry(
    term: 'Ice bath (thermal shock)',
    definition:
        'Plunging hot food into ice water right after boiling to halt '
        'cooking, lock in vibrant green color, or ease peeling.',
  ),
  CookingGlossaryEntry(
    term: 'Infuse',
    definition:
        'Extract aromas and flavors from herbs, spices, tea, or citrus zest '
        'by steeping them in a hot or cold liquid.',
  ),
  CookingGlossaryEntry(
    term: 'Julienne',
    definition: 'Cut into thin, matchstick-like strips.',
  ),
  CookingGlossaryEntry(
    term: 'Lacto-fermentation',
    definition:
        'Brine fermentation driven by lactic acid bacteria that preserves '
        'vegetables (sauerkraut, kimchi) and creates tangy complexity.',
  ),
  CookingGlossaryEntry(
    term: 'Low-temperature cooking',
    definition:
        'Gentle, extended cooking between 50 °C and 85 °C that yields very '
        'tender, juicy textures with minimal moisture loss.',
  ),
  CookingGlossaryEntry(
    term: 'Macédoine',
    definition:
        'Uniform medium dice cut (about 5 mm), larger than brunoise, common '
        'for vegetables and fruit.',
  ),
  CookingGlossaryEntry(
    term: 'Macerate',
    definition:
        'Steep fruit or other foods in sugar, alcohol, vinegar, or spices to '
        'soften them and intensify their flavor.',
  ),
  CookingGlossaryEntry(
    term: 'Maillard reaction',
    definition:
        'Chemical reaction between amino acids and sugars above ~140 °C that '
        'browns seared meats, bread crusts, and roasted vegetables with rich '
        'toasty aromas.',
  ),
  CookingGlossaryEntry(
    term: 'Mandoline',
    definition:
        'Kitchen slicer with an adjustable blade for cutting razor-thin, '
        'perfectly even slices or strips.',
  ),
  CookingGlossaryEntry(
    term: 'Marinate',
    definition: 'Soak food in a seasoned mixture to tenderize and flavor it.',
  ),
  CookingGlossaryEntry(
    term: 'Meat doneness',
    definition:
        'Internal cooking stage of meat (blue, rare, medium-rare, medium, '
        'well-done), measured accurately with a probe thermometer.',
  ),
  CookingGlossaryEntry(
    term: 'Mirepoix',
    definition:
        'Classic aromatic base of chopped vegetables (traditionally onion, '
        'carrot, and celery) used to build stocks, sauces, and stews.',
  ),
  CookingGlossaryEntry(
    term: 'Mise en place',
    definition:
        'French for "everything in its place": weighing, washing, chopping, '
        'and organizing all ingredients and tools before turning on the heat.',
  ),
  CookingGlossaryEntry(
    term: 'Nappe',
    definition:
        'Coat food evenly with a sauce, or the consistency at which a sauce '
        'clings smoothly to the back of a spoon.',
  ),
  CookingGlossaryEntry(
    term: 'Pantry staples',
    definition:
        'Core long-lasting ingredients (oil, legumes, rice, pasta, canned '
        'goods, spices) that let you put together complete meals anytime.',
  ),
  CookingGlossaryEntry(
    term: 'Paysanne',
    definition:
        'Thin vegetable cut (1-2 mm) in flat squares, triangles, or rounds, '
        'ideal for soups and light sautés.',
  ),
  CookingGlossaryEntry(
    term: 'Pinch',
    definition:
        'Informal measure equal to the small amount of salt or spice picked '
        'up between thumb and forefinger (roughly 0.3-0.5 g).',
  ),
  CookingGlossaryEntry(
    term: 'Poach',
    definition: 'Cook food in liquid just below boiling point.',
  ),
  CookingGlossaryEntry(
    term: 'Probe thermometer',
    definition:
        'Instrument used to read the exact internal temperature of meats, '
        'breads, oils, or syrups so you never over- or undercook.',
  ),
  CookingGlossaryEntry(
    term: 'Reduce',
    definition: 'Boil a liquid to evaporate water and concentrate flavors.',
  ),
  CookingGlossaryEntry(
    term: 'Resting meat',
    definition:
        'Letting roasted or seared meat sit for several minutes before '
        'slicing so juices redistribute and stay inside the meat.',
  ),
  CookingGlossaryEntry(
    term: 'Ribbon stage',
    definition:
        'Point when whipped eggs and sugar turn pale and thick enough to fall '
        'from the beaters in a ribbon that holds its shape briefly.',
  ),
  CookingGlossaryEntry(
    term: 'Roux',
    definition:
        'Cooked equal-parts mixture of fat (butter or oil) and flour used to '
        'thicken sauces; ranges from white to blond to dark depending on '
        'cooking time.',
  ),
  CookingGlossaryEntry(
    term: 'Sauté',
    definition: 'Cook over high heat with little oil, stirring constantly.',
  ),
  CookingGlossaryEntry(
    term: 'Scald',
    definition:
        'Briefly immerse food in boiling water to loosen skins (like tomatoes '
        'or almonds) or soften texture.',
  ),
  CookingGlossaryEntry(
    term: 'Score',
    definition:
        'Make shallow cuts into fish skin, meat fat, or bread dough to aid '
        'even cooking, release steam, or control expansion.',
  ),
  CookingGlossaryEntry(
    term: 'Sear',
    definition:
        'Brown the surface of meat or fish quickly over very high heat to '
        'build crust and deep flavor before finishing cooking.',
  ),
  CookingGlossaryEntry(
    term: 'Sift',
    definition:
        'Pass dry ingredients (flour, cocoa, powdered sugar) through a fine '
        'mesh sieve to remove lumps and aerate them.',
  ),
  CookingGlossaryEntry(
    term: 'Simmer',
    definition: 'Cook in liquid over very gentle heat without a rolling boil.',
  ),
  CookingGlossaryEntry(
    term: 'Skim',
    definition:
        'Remove foam, impurities, and excess fat from the surface of stocks, '
        'stews, or jams using a skimmer or ladle.',
  ),
  CookingGlossaryEntry(
    term: 'Smoke',
    definition:
        'Expose food to smoke, usually from wood, to preserve it and add '
        'characteristic flavor.',
  ),
  CookingGlossaryEntry(
    term: 'Smoke point',
    definition:
        'Temperature at which an oil or fat begins to break down and smoke, '
        'producing bitter tastes and unwanted compounds.',
  ),
  CookingGlossaryEntry(
    term: 'Sofrito',
    definition:
        'Slow-cooked Mediterranean aromatic base made with oil and diced '
        'vegetables such as onion, garlic, pepper, and tomato.',
  ),
  CookingGlossaryEntry(
    term: 'Sourdough starter',
    definition:
        'Living culture of flour and water fermented by wild yeasts and '
        'lactic bacteria that naturally leavens bread and deepens its flavor.',
  ),
  CookingGlossaryEntry(
    term: 'Sous-vide',
    definition:
        'Hold food at a precise constant temperature, often with a water bath '
        'or circulator.',
  ),
  CookingGlossaryEntry(
    term: 'Starch',
    definition:
        'Carbohydrate found in grains, potatoes, and legumes that absorbs '
        'liquid when heated and acts as a natural thickener.',
  ),
  CookingGlossaryEntry(
    term: 'Steam',
    definition:
        'Cook food suspended over boiling water without direct contact with '
        'the liquid.',
  ),
  CookingGlossaryEntry(
    term: 'Stew',
    definition: 'Cook slowly in a little liquid, usually in a covered pot.',
  ),
  CookingGlossaryEntry(
    term: 'Stock',
    definition:
        'Flavorful base liquid made by gently simmering bones, shells, or '
        'vegetables with aromatics; underpins sauces, soups, and rice dishes.',
  ),
  CookingGlossaryEntry(
    term: 'Sweat',
    definition:
        'Cook over medium heat with a little fat, stirring, until softened '
        'and aromatic.',
  ),
  CookingGlossaryEntry(
    term: 'Sweat (sofrito)',
    definition:
        'Cook over medium-low heat with oil until ingredients are tender and '
        'aromatic.',
  ),
  CookingGlossaryEntry(
    term: 'Temper',
    definition:
        'Bring an ingredient (meat, butter, eggs, or chocolate) to room '
        'temperature or a controlled temperature curve before cooking or '
        'working with it.',
  ),
  CookingGlossaryEntry(
    term: 'Thread stage',
    definition:
        'Sugar syrup stage (106-112 °C) where a cooled drop stretches into a '
        'thin thread between two fingers; used in pastry and confectionery.',
  ),
  CookingGlossaryEntry(
    term: 'Truss',
    definition:
        'Tie meat or poultry with kitchen twine so it holds a compact shape '
        'and roasts evenly.',
  ),
  CookingGlossaryEntry(
    term: 'Umami',
    definition:
        'Fifth basic taste—savory and deep—naturally abundant in ripe '
        'tomatoes, aged cheeses, mushrooms, soy sauce, anchovies, and rich '
        'stocks.',
  ),
  CookingGlossaryEntry(
    term: 'Whip to stiff peaks',
    definition:
        'Beat egg whites until they form firm peaks that hold their shape.',
  ),
  CookingGlossaryEntry(
    term: 'Wok',
    definition:
        'Deep, concave Asian pan that concentrates intense heat at the base, '
        'ideal for fast high-heat stir-frying.',
  ),
];

const _defaultIt = <CookingGlossaryEntry>[
  CookingGlossaryEntry(
    term: 'Acidità',
    definition:
        'Nota gustativa data da agrumi, aceto, vino o fermentati che '
        'bilancia i grassi, esalta gli altri sapori e dona freschezza al piatto.',
  ),
  CookingGlossaryEntry(
    term: 'Affumicare',
    definition:
        'Esporre gli alimenti al fumo, di solito di legna, per conservarli e '
        'conferire un sapore caratteristico.',
  ),
  CookingGlossaryEntry(
    term: 'Al dente',
    definition:
        'Punto di cottura in cui pasta o riso sono cotti ma ancora sodi al '
        'morso.',
  ),
  CookingGlossaryEntry(
    term: 'Amido',
    definition:
        'Carboidrato presente in cereali, patate e legumi che assorbe liquidi '
        'con il calore e agisce da addensante naturale.',
  ),
  CookingGlossaryEntry(
    term: 'Bagnomaria',
    definition:
        'Cuocere gli alimenti mettendo il recipiente dentro un altro con acqua '
        'calda o bollente, per controllare la temperatura.',
  ),
  CookingGlossaryEntry(
    term: 'Bastoncini (bâtonnet)',
    definition:
        'Taglio rettangolare in strisce spesse circa 6 mm, base delle patatine '
        'fritte classiche e dei pinzimoni.',
  ),
  CookingGlossaryEntry(
    term: 'Batch cooking',
    definition:
        'Organizzazione in cucina che consiste nel preparare più basi o piatti '
        'in un’unica sessione per combinarli durante la settimana.',
  ),
  CookingGlossaryEntry(
    term: 'Besciamella',
    definition:
        'Salsa madre preparata con un roux bianco (burro e farina) e latte, '
        'insaporita tradizionalmente con sale, pepe e noce moscata.',
  ),
  CookingGlossaryEntry(
    term: 'Bouquet garni',
    definition:
        'Mazzetto di erbe aromatiche (di solito alloro, timo e prezzemolo) '
        'legato o avvolto in garza per profumare brodi e stufati e rimuoverlo '
        'a fine cottura.',
  ),
  CookingGlossaryEntry(
    term: 'Brasare',
    definition:
        'Cuocere lentamente con poco liquido in una pentola coperta fino a '
        'tenerezza.',
  ),
  CookingGlossaryEntry(
    term: 'Brunoise',
    definition:
        'Taglio a dadini molto piccoli e uniformi, tipico per le verdure.',
  ),
  CookingGlossaryEntry(
    term: 'Calore residuo',
    definition:
        'Calore trattenuto da un alimento dopo averlo tolto dal fuoco o dal '
        'forno, che continua a cuocerne l’interno durante il riposo.',
  ),
  CookingGlossaryEntry(
    term: 'Caramellare',
    definition:
        'Riscaldare zucchero o alimenti fino a ottenere un colore ambrato e un '
        'sapore più intenso.',
  ),
  CookingGlossaryEntry(
    term: 'Catena del freddo',
    definition:
        'Mantenimento continuo di alimenti refrigerati o surgelati a '
        'temperature sicure dall’acquisto alla preparazione per evitare la '
        'proliferazione batterica.',
  ),
  CookingGlossaryEntry(
    term: 'Chiarificare',
    definition:
        'Rendere un liquido (come brodo o burro) trasparente eliminando le '
        'impurità.',
  ),
  CookingGlossaryEntry(
    term: 'Chiffonade',
    definition:
        'Taglio a striscioline sottilissime di foglie verdi o erbe aromatiche '
        '(basilico, spinaci) arrotolate prima di tagliarle.',
  ),
  CookingGlossaryEntry(
    term: 'Coltello da chef',
    definition:
        'Coltello multiuso a lama larga (18-22 cm) pensato per tritare, '
        'affettare e tagliare la maggior parte degli ingredienti.',
  ),
  CookingGlossaryEntry(
    term: 'Concassé',
    definition:
        'Tecnica di sbollentatura, pelatura, eliminazione dei semi e taglio a '
        'dadini piccoli, usata soprattutto per i pomodori.',
  ),
  CookingGlossaryEntry(
    term: 'Confit',
    definition:
        'Cuocere a bassa temperatura nel grasso o nell’olio per lungo tempo '
        'per conservarli.',
  ),
  CookingGlossaryEntry(
    term: 'Contaminazione crociata',
    definition:
        'Trasferimento accidentale di batteri o allergeni da un alimento '
        '(specie crudo) a un altro tramite taglieri, coltelli, mani o superfici.',
  ),
  CookingGlossaryEntry(
    term: 'Cottura a bassa temperatura',
    definition:
        'Cottura prolungata tra 50 °C e 85 °C che garantisce consistenze molto '
        'tenere e succose con minima perdita di umidità.',
  ),
  CookingGlossaryEntry(
    term: 'Court-bouillon',
    definition:
        'Liquido aromatico con acqua, verdure, erbe e un elemento acido (vino '
        'o aceto) usato per affogare pesci e crostacei.',
  ),
  CookingGlossaryEntry(
    term: 'Cuocere a vapore',
    definition:
        'Cuocere alimenti sospesi sopra acqua bollente senza contatto diretto '
        'con il liquido.',
  ),
  CookingGlossaryEntry(
    term: 'Dashi',
    definition:
        'Brodo base della cucina giapponese preparato velocemente con alga '
        'kombu e fiocchi di tonnetto essiccato o funghi shiitake, ricco di '
        'umami.',
  ),
  CookingGlossaryEntry(
    term: 'Dissalare',
    definition:
        'Immergere un alimento sotto sale (come il baccalà) in acqua fredda '
        'cambiandola più volte per eliminare il sale in eccesso.',
  ),
  CookingGlossaryEntry(
    term: 'Disossare',
    definition:
        'Rimuovere le ossa da carni o pollame, o il nocciolo dalla frutta, '
        'mantenendo il pezzo il più integro possibile.',
  ),
  CookingGlossaryEntry(
    term: 'Emulsionare',
    definition:
        'Unire due liquidi che di solito non si mescolano (come olio e aceto) '
        'in una miscela omogenea.',
  ),
  CookingGlossaryEntry(
    term: 'Emulsione',
    definition:
        'Miscela stabile o temporanea di due liquidi immiscibili (grasso e '
        'acqua), come maionese o vinaigrette.',
  ),
  CookingGlossaryEntry(
    term: 'Escabeche',
    definition:
        'Preparazione e metodo di conservazione con olio, aceto, alloro, pepe '
        'e spezie, tipico per pesce, pollame o verdure.',
  ),
  CookingGlossaryEntry(
    term: 'Fermentare',
    definition:
        'Trasformare gli alimenti grazie a lieviti o batteri benefici che '
        'sviluppano aroma, acidità, lievitazione o conservazione.',
  ),
  CookingGlossaryEntry(
    term: 'Fermentazione lattica',
    definition:
        'Fermentazione in salamoia con batteri lattici che producono acido '
        'lattico, conservando verdure (crauti, kimchi) con gusto acidulo.',
  ),
  CookingGlossaryEntry(
    term: 'Flambé',
    definition:
        'Versare alcol sul cibo e incendiarlo brevemente per aggiungere sapore '
        'senza troppo liquido extra.',
  ),
  CookingGlossaryEntry(
    term: 'Fondo',
    definition:
        'Brodo base saporito ottenuto cuocendo lentamente ossa, lische o '
        'verdure con aromi; è il pilastro di salse, risotti e stufati.',
  ),
  CookingGlossaryEntry(
    term: 'Fumetto',
    definition:
        'Fondo leggero e profumato preparato con lische e teste di pesce '
        'bianco, verdure e vino bianco, a cottura breve (20-30 min).',
  ),
  CookingGlossaryEntry(
    term: 'Ganache',
    definition:
        'Emulsione cremosa di cioccolato e panna calda usata in pasticceria '
        'come farcitura, glassa o base per tartufi.',
  ),
  CookingGlossaryEntry(
    term: 'Gelatinizzazione',
    definition:
        'Processo in cui i granuli di amido assorbono liquido caldo, si '
        'gonfiano e addensano salse, creme o risotti.',
  ),
  CookingGlossaryEntry(
    term: 'Glassare',
    definition:
        'Coprire gli alimenti con un rivestimento lucido, dolce o salato, '
        'cucinando o spennellando.',
  ),
  CookingGlossaryEntry(
    term: 'Glutine',
    definition:
        'Rete proteica che si forma idratando e impastando farine di grano e '
        'cereali affini, dando elasticità e struttura a pane e impasti.',
  ),
  CookingGlossaryEntry(
    term: 'Gratín',
    definition:
        'Cuocere in forno con calore intenso in superficie fino a formare uno '
        'strato dorato e croccante.',
  ),
  CookingGlossaryEntry(
    term: 'Idratazione (panificazione)',
    definition:
        'Percentuale di acqua rispetto al peso totale della farina; maggiore '
        'idratazione dà mollica più alveolata ma impasto più appiccicoso.',
  ),
  CookingGlossaryEntry(
    term: 'Imbrunimento enzimatico',
    definition:
        'Annerimento naturale di frutta e verdura tagliate (mela, avocado, '
        'carciofo) a contatto con l’aria; si rallenta con acido (limone) o '
        'freddo.',
  ),
  CookingGlossaryEntry(
    term: 'Impanare',
    definition:
        'Passare un alimento in farina, uovo sbattuto e pangrattato (o panko) '
        'prima di friggerlo o infornarlo per una crosta croccante.',
  ),
  CookingGlossaryEntry(
    term: 'Incidere',
    definition:
        'Praticare tagli superficiali su pelle di pesce, grasso di carne o '
        'impasto del pane per favorire cottura, uscita del vapore o forma.',
  ),
  CookingGlossaryEntry(
    term: 'Infarinare',
    definition:
        'Ricoprire leggermente un alimento di farina per evitare che si '
        'attacchi, dorarlo meglio o aiutare ad addensare il sugo.',
  ),
  CookingGlossaryEntry(
    term: 'Infondere',
    definition:
        'Estrarre aromi da erbe, spezie, tè o scorze di agrumi lasciandoli in '
        'ammollo in un liquido caldo o freddo.',
  ),
  CookingGlossaryEntry(
    term: 'Julienne',
    definition: 'Tagliare a striscioline sottili come fiammiferi.',
  ),
  CookingGlossaryEntry(
    term: 'Legare (cucina)',
    definition:
        'Addensare o dare coesione a una salsa o crema usando amido, roux, '
        'tuorlo d’uovo, panna o riduzione; anche legare carni con spago da '
        'cucina per una cottura uniforme.',
  ),
  CookingGlossaryEntry(
    term: 'Lessare',
    definition:
        'Cuocere alimenti in un liquido appena sotto il punto di ebollizione.',
  ),
  CookingGlossaryEntry(
    term: 'Lievito madre',
    definition:
        'Coltura viva di farina e acqua fermentata con lieviti e batteri '
        'lattici naturali che fa lievitare il pane migliorandone aroma e '
        'conservazione.',
  ),
  CookingGlossaryEntry(
    term: 'Macedonia',
    definition:
        'Taglio a dadini medi e regolari (circa 5 mm), più grande della '
        'brunoise, comune per verdure e frutta.',
  ),
  CookingGlossaryEntry(
    term: 'Macerare',
    definition:
        'Lasciare frutta o altri ingredienti con zucchero, alcol, aceto o '
        'spezie per ammorbidirli e potenziarne l’aroma.',
  ),
  CookingGlossaryEntry(
    term: 'Mandolina',
    definition:
        'Utensile con lama regolabile per ottenere fette o listarelle molto '
        'sottili e perfettamente uniformi.',
  ),
  CookingGlossaryEntry(
    term: 'Marinare',
    definition:
        'Immergere gli alimenti in una miscela aromatizzata per intenerirli e '
        'insaporirli.',
  ),
  CookingGlossaryEntry(
    term: 'Mirepoix',
    definition:
        'Base aromatica di verdure tritate (tradizionalmente cipolla, carota e '
        'sedano) usata come fondo per brodi, salse e stufati.',
  ),
  CookingGlossaryEntry(
    term: 'Mise en place',
    definition:
        'Espressione francese ("ogni cosa al suo posto") che consiste nel '
        'pesare, lavare, tagliare e predisporre ingredienti e utensili prima '
        'di iniziare a cucinare.',
  ),
  CookingGlossaryEntry(
    term: 'Montare a nastro',
    definition:
        'Punto di montatura di uova e zucchero in cui il composto chiaro '
        'ricade dalle fruste formando un nastro visibile per alcuni secondi.',
  ),
  CookingGlossaryEntry(
    term: 'Montare a neve',
    definition:
        'Montare gli albumi finché formano picchi fermi e mantengono la forma.',
  ),
  CookingGlossaryEntry(
    term: 'Nappare',
    definition:
        'Ricoprire in modo uniforme un alimento con una salsa densa; indica '
        'anche il punto in cui la salsa vela il dorso di un cucchiaio.',
  ),
  CookingGlossaryEntry(
    term: 'Paesana (paysanne)',
    definition:
        'Taglio di verdure in lamelle sottili (1-2 mm) quadrate, triangolari '
        'o tonde, ideale per zuppe e contorni.',
  ),
  CookingGlossaryEntry(
    term: 'Pestare (al mortaio)',
    definition:
        'Schiacciare ingredienti (aglio, spezie, frutta secca, pane) nel '
        'mortaio fino a ottenere una pasta aromatica per salse e stufati.',
  ),
  CookingGlossaryEntry(
    term: 'Pizzico',
    definition:
        'Misura indicativa pari alla piccola quantità di sale o spezia presa '
        'tra pollice e indice (circa 0,3-0,5 g).',
  ),
  CookingGlossaryEntry(
    term: 'Punto della carne',
    definition:
        'Grado di cottura interna della carne (al sangue, media, ben cotta), '
        'misurabile con precisione tramite termometro a sonda.',
  ),
  CookingGlossaryEntry(
    term: 'Punto di filo',
    definition:
        'Stadio dello sciroppo di zucchero (106-112 °C) in cui una goccia tra '
        'due dita forma un filo sottile; usato in pasticceria.',
  ),
  CookingGlossaryEntry(
    term: 'Punto di fumo',
    definition:
        'Temperatura alla quale un olio o grasso inizia a degradarsi e fumare, '
        'sviluppando note amare e sostanze indesiderate.',
  ),
  CookingGlossaryEntry(
    term: 'Reazione di Maillard',
    definition:
        'Reazione chimica tra proteine e zuccheri oltre ~140 °C che dora '
        'carni, pane e verdure arrostite creando aromi tostati complessi.',
  ),
  CookingGlossaryEntry(
    term: 'Ridurre',
    definition:
        'Far bollire un liquido per evaporare l’acqua e concentrare i sapori.',
  ),
  CookingGlossaryEntry(
    term: 'Riposo della carne',
    definition:
        'Attendere alcuni minuti dopo aver arrostito o scottato una carne '
        'prima di tagliarla affinché i succhi si ridistribuiscano all’interno.',
  ),
  CookingGlossaryEntry(
    term: 'Rosolare (sigillare)',
    definition:
        'Dorare rapidamente la superficie di carne o pesce a fuoco molto alto '
        'per creare una crosticina saporita prima di completare la cottura.',
  ),
  CookingGlossaryEntry(
    term: 'Roux',
    definition:
        'Miscela cotta in parti uguali di grasso (burro o olio) e farina per '
        'addensare salse; può essere bianco, biondo o bruno secondo la '
        'tostatura.',
  ),
  CookingGlossaryEntry(
    term: 'Salamoia',
    definition:
        'Soluzione di acqua e sale (talvolta con zucchero e spezie) usata per '
        'conservare alimenti o mantenere carni e pollame più succosi.',
  ),
  CookingGlossaryEntry(
    term: 'Salagione / stagionatura',
    definition:
        'Conservare e trasformare un alimento con sale, zucchero, aria o fumo, '
        'riducendone l’umidità e concentrandone il sapore.',
  ),
  CookingGlossaryEntry(
    term: 'Saltare',
    definition: 'Cuocere a fuoco alto con poco olio, mescolando continuamente.',
  ),
  CookingGlossaryEntry(
    term: 'Sbollentare',
    definition:
        'Immergere brevemente un alimento in acqua bollente per pelarlo più '
        'facilmente (come pomodori o mandorle) o ammorbidirlo.',
  ),
  CookingGlossaryEntry(
    term: 'Scalciare / spaccare (patate)',
    definition:
        'Spezzare con il coltello il finale del taglio delle patate affinché '
        'rilascino più amido e addensino naturalmente lo stufato.',
  ),
  CookingGlossaryEntry(
    term: 'Schiumare',
    definition:
        'Eliminare con schiumarola o mestolo schiuma, impurità e grasso in '
        'eccesso dalla superficie di brodi, stufati o marmellate.',
  ),
  CookingGlossaryEntry(
    term: 'Scorte di dispensa',
    definition:
        'Insieme di ingredienti base durevoli (olio, legumi, riso, pasta, '
        'conserve, spezie) che permettono di cucinare pasti completi in ogni '
        'momento.',
  ),
  CookingGlossaryEntry(
    term: 'Scottare',
    definition:
        'Bollire brevemente gli alimenti e raffreddarli subito in acqua e '
        'ghiaccio per conservare colore e texture.',
  ),
  CookingGlossaryEntry(
    term: 'Setacciare',
    definition:
        'Passare ingredienti secchi (farina, cacao, zucchero a velo) al '
        'setaccio fine per eliminare i grumi e incorporarvi aria.',
  ),
  CookingGlossaryEntry(
    term: 'Sfumare',
    definition:
        'Sciogliere i residui caramellati sul fondo della padella con un '
        'liquido caldo (vino, brodo, ecc.).',
  ),
  CookingGlossaryEntry(
    term: 'Shock termico',
    definition:
        'Raffreddamento rapido in acqua e ghiaccio dopo la bollitura per '
        'fermare la cottura, fissare il colore verde o facilitare la pelatura.',
  ),
  CookingGlossaryEntry(
    term: 'Sobollire',
    definition:
        'Cuocere in liquido a fuoco molto dolce, senza bollitura vivace.',
  ),
  CookingGlossaryEntry(
    term: 'Soffriggere',
    definition:
        'Cuocere a fuoco medio-basso con olio fino a quando gli ingredienti '
        'sono teneri e aromatici.',
  ),
  CookingGlossaryEntry(
    term: 'Soffritto',
    definition:
        'Base aromatica mediterranea cotta dolcemente con olio e ortaggi '
        'tritati come cipolla, aglio, peperone o pomodoro.',
  ),
  CookingGlossaryEntry(
    term: 'Sous-vide',
    definition:
        'Mantenere gli alimenti a una temperatura costante e precisa, spesso '
        'con bagnomaria o circolatore.',
  ),
  CookingGlossaryEntry(
    term: 'Stufare',
    definition:
        'Cuocere lentamente con poco liquido, di solito in una pentola coperta.',
  ),
  CookingGlossaryEntry(
    term: 'Stufare (soffritto)',
    definition:
        'Cuocere a fuoco medio con un po’ di grasso, mescolando, fino a quando '
        'l’alimento è dorato o tenero.',
  ),
  CookingGlossaryEntry(
    term: 'Temperare',
    definition:
        'Portare un ingrediente (carne, burro, uova o cioccolato) a '
        'temperatura ambiente o su una curva termica precisa prima di usarlo.',
  ),
  CookingGlossaryEntry(
    term: 'Temperatura di sicurezza alimentare',
    definition:
        'Fascia di rischio tra 5 °C e 60 °C in cui proliferano i batteri; '
        'conservare sotto i 4 °C e cuocere pollame e macinati almeno a 74 °C.',
  ),
  CookingGlossaryEntry(
    term: 'Termometro a sonda',
    definition:
        'Strumento per misurare la temperatura interna esatta di carni, pane, '
        'oli o sciroppi ed evitare cotture imprecise.',
  ),
  CookingGlossaryEntry(
    term: 'Trinciare',
    definition:
        'Tagliare in porzioni regolari carni arrosto o pollame seguendo la '
        'direzione corretta delle fibre.',
  ),
  CookingGlossaryEntry(
    term: 'Umami',
    definition:
        'Quinto gusto fondamentale, sapido e avvolgente, presente in pomodori '
        'maturi, formaggi stagionati, funghi, salsa di soia, acciughe e brodi.',
  ),
  CookingGlossaryEntry(
    term: 'Wok',
    definition:
        'Padella profonda e concava di origine asiatica che concentra calore '
        'intenso sul fondo, ideale per saltare rapidamente a fuoco vivo.',
  ),
];
