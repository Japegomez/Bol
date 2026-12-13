// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Galician (`gl`).
class AppLocalizationsGl extends AppLocalizations {
  AppLocalizationsGl([String locale = 'gl']) : super(locale);

  @override
  String get appName => 'Böl';

  @override
  String get languageEnglish => 'Inglés';

  @override
  String get languageSpanish => 'Castelán';

  @override
  String get languageBasque => 'Euskera';

  @override
  String get languageCatalan => 'Catalán';

  @override
  String get languageGalician => 'Galego';

  @override
  String get languagePortuguese => 'Portugués';

  @override
  String get languageItalian => 'Italiano';

  @override
  String get languageSystemDefault => 'Idioma do sistema';

  @override
  String get languageTitle => 'Idioma';

  @override
  String get cancel => 'Cancelar';

  @override
  String get save => 'Gardar';

  @override
  String get delete => 'Eliminar';

  @override
  String get confirm => 'Confirmar';

  @override
  String get add => 'Engadir';

  @override
  String get edit => 'Editar';

  @override
  String get remove => 'Quitar';

  @override
  String get clear => 'Limpar';

  @override
  String get retry => 'Reintentar';

  @override
  String get understood => 'Entendido';

  @override
  String get optional => 'Opcional';

  @override
  String get requiredField => 'Obrigatorio';

  @override
  String errorWithMessage(String message) {
    return 'Erro: $message';
  }

  @override
  String get navExplore => 'Explorar';

  @override
  String get navRecipeBook => 'Receitas';

  @override
  String get navPlanner => 'Plan';

  @override
  String get navShopping => 'Compra';

  @override
  String get navProfile => 'Perfil';

  @override
  String get exploreUnavailableOffline =>
      'Explorar non está dispoñible sen conexión';

  @override
  String get loginTagline => 'Planifica as túas comidas semanais';

  @override
  String get sessionExpiredMessage =>
      'A túa sesión caducou. Inicia sesión de novo.';

  @override
  String get supabaseNotConfigured =>
      'Supabase non configurado. Copia dart_defines.example.json a dart_defines.json e engade SUPABASE_URL / SUPABASE_ANON_KEY.';

  @override
  String get captchaRequired => 'Completa a verificación';

  @override
  String get captchaFailed => 'A verificación fallou. Téntao de novo.';

  @override
  String get turnstileNotConfigured =>
      'A verificación non está dispoñible agora. Téntao máis tarde.';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Contrasinal';

  @override
  String get enterEmail => 'Introduce o teu email';

  @override
  String get enterPassword => 'Introduce o teu contrasinal';

  @override
  String get signIn => 'Iniciar sesión';

  @override
  String get continueWithGoogle => 'Continuar con Google';

  @override
  String get googleSignInFailed =>
      'Non se puido iniciar sesión con Google. Téntao de novo.';

  @override
  String get continueWithApple => 'Continuar con Apple';

  @override
  String get forgotPasswordLink => 'Esqueciches o contrasinal?';

  @override
  String get noAccountRegister => 'Non tes conta? Rexístrate';

  @override
  String get createAccountTitle => 'Crear conta';

  @override
  String registerInApp(String appName) {
    return 'Rexístrate en $appName';
  }

  @override
  String get usernameLabel => 'Nome de usuario';

  @override
  String get enterUsername => 'Introduce o teu nome de usuario';

  @override
  String get minTwoCharacters => 'Mínimo 2 caracteres';

  @override
  String get invalidEmail => 'Email non válido';

  @override
  String get enterPasswordRegister => 'Introduce un contrasinal';

  @override
  String get minSixCharacters => 'Mínimo 6 caracteres';

  @override
  String get passwordTooShort =>
      'O contrasinal debe ter polo menos 8 caracteres';

  @override
  String get passwordTooWeak =>
      'O contrasinal debe incluír unha minúscula, unha maiúscula, un número e un símbolo';

  @override
  String get confirmPasswordLabel => 'Confirmar contrasinal';

  @override
  String get confirmYourPassword => 'Confirma o teu contrasinal';

  @override
  String get passwordsDoNotMatch => 'Os contrasinais non coinciden';

  @override
  String get changePasswordTitle => 'Cambiar contrasinal';

  @override
  String get currentPasswordLabel => 'Contrasinal actual';

  @override
  String get newPasswordLabel => 'Novo contrasinal';

  @override
  String get enterCurrentPassword => 'Introduce o teu contrasinal actual';

  @override
  String get passwordChanged => 'Contrasinal actualizado';

  @override
  String get currentPasswordIncorrect => 'O contrasinal actual non é correcto';

  @override
  String get passwordSameAsCurrent =>
      'O novo contrasinal debe ser distinto do actual';

  @override
  String get mustAcceptTerms =>
      'Debes aceptar os Termos e a Política de Privacidade';

  @override
  String get acceptTermsPrefix => 'Acepto os';

  @override
  String get termsLink => 'Termos';

  @override
  String get andThe => 'e a';

  @override
  String get privacyPolicyLink => 'Política de Privacidade';

  @override
  String get alreadyHaveAccount => 'Xa tes conta? Inicia sesión';

  @override
  String get checkYourEmail => 'Revisa o teu email';

  @override
  String confirmationEmailSent(String email) {
    return 'Enviamos unha ligazón de confirmación a $email. Confirma a túa conta antes de iniciar sesión.';
  }

  @override
  String get goToSignIn => 'Ir ao inicio de sesión';

  @override
  String get recoverPasswordTitle => 'Recuperar contrasinal';

  @override
  String get forgotPasswordInstructions =>
      'Introduce o teu email e enviarémosche unha ligazón para restablecer o contrasinal.';

  @override
  String get sendResetLink => 'Enviar ligazón';

  @override
  String get backToSignIn => 'Volver ao inicio de sesión';

  @override
  String get emailSent => 'Email enviado';

  @override
  String resetEmailSentIfExists(String email) {
    return 'Se existe unha conta con $email, recibirás unha ligazón para restablecer o contrasinal.';
  }

  @override
  String get showPassword => 'Mostrar contrasinal';

  @override
  String get hidePassword => 'Ocultar contrasinal';

  @override
  String get recipeBookTitle => 'Receitar';

  @override
  String get cookingGlossaryTooltip => 'Glosario culinario';

  @override
  String get newRecipeTooltip => 'Nova receita';

  @override
  String get searchByName => 'Buscar por nome';

  @override
  String get noRecipesFoundForSearch =>
      'Non se atopou ningunha receita relacionada coa busca. Créaa ti mesmo.';

  @override
  String get noRecipesYet => 'Aínda non hai receitas';

  @override
  String get sortAlphabetical => 'Alfabético';

  @override
  String get alphabeticalOrder => 'Orde alfabética';

  @override
  String get favoritesFilter => 'Favoritos';

  @override
  String get favoriteRecipeTooltip => 'Engadir a favoritos';

  @override
  String get unfavoriteRecipeTooltip => 'Quitar de favoritos';

  @override
  String get noFavoriteRecipes =>
      'Aínda non hai receitas favoritas. Márcaas coa estrela para atopalas aquí.';

  @override
  String get createFirstRecipe => 'Crear primeira receita';

  @override
  String servingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count racións',
      one: '1 ración',
    );
    return '$_temp0';
  }

  @override
  String servingsCountShort(int count) {
    return '$count r.';
  }

  @override
  String get deleteRecipeTitle => 'Eliminar receita';

  @override
  String deleteRecipeConfirm(String title) {
    return 'Seguro que queres eliminar \"$title\"?';
  }

  @override
  String deleteRecipeConfirmPlanned(String title) {
    return '\"$title\" está no planificador. Ao eliminala tamén se quitará do plan e os seus ingredientes da lista da compra. Continuar?';
  }

  @override
  String get publishRecipeTitle => 'Publicar receita';

  @override
  String publishRecipeMessage(String appName) {
    return 'Esta receita será visible para todos os usuarios de $appName. Poderás despublicala en calquera momento.';
  }

  @override
  String get makeRecipePrivateTitle => 'Facer receita privada';

  @override
  String get makeRecipePrivateMessageDetail =>
      'A receita deixará de ser visible en Explorar. Conservaranse as valoracións existentes.';

  @override
  String get makeRecipePrivateMessageForm =>
      'A receita deixará de ser visible en Explorar.';

  @override
  String get publish => 'Publicar';

  @override
  String get makePrivate => 'Facer privada';

  @override
  String visibilityChangeError(String error) {
    return 'Erro ao cambiar a visibilidade: $error';
  }

  @override
  String get publicBadge => 'Pública';

  @override
  String get privateBadge => 'Privada';

  @override
  String prepTimeMin(int minutes) {
    return 'Prep: $minutes min';
  }

  @override
  String cookTimeMin(int minutes) {
    return 'Cocción: $minutes min';
  }

  @override
  String get forkedRecipeTitle => 'Receita gardada doutro usuario';

  @override
  String get forkedRecipeCannotPublish =>
      'As receitas forkeadas non se poden publicar en Explorar.';

  @override
  String get publicRecipeSwitch => 'Receita pública';

  @override
  String get visibleInExplore => 'Visible en Explorar para todos os usuarios';

  @override
  String get onlyInRecipeBook => 'Só visible no teu receitar';

  @override
  String get ingredientsSection => 'Ingredientes';

  @override
  String get noIngredients => 'Sen ingredientes';

  @override
  String get preparationSection => 'Elaboración';

  @override
  String get noSteps => 'Sen pasos';

  @override
  String get tipsSection => 'Consellos';

  @override
  String get nutritionPerServing => 'Nutrición (por ración)';

  @override
  String get calories => 'Calorías';

  @override
  String get protein => 'Proteínas';

  @override
  String get carbohydrates => 'Hidratos de carbono';

  @override
  String get fat => 'Graxas';

  @override
  String get fiber => 'Fibra';

  @override
  String nutritionChip(String label, String value) {
    return '$label: $value';
  }

  @override
  String get newRecipeTitle => 'Nova receita';

  @override
  String get editRecipeTitle => 'Editar receita';

  @override
  String get photoRequiresConnection =>
      'Necesitas conexión para engadir ou cambiar a foto da receita';

  @override
  String get householdEditRequiresConnection =>
      'Sen conexión: a edición en modo fogar require conexión';

  @override
  String get nameLabel => 'Nome';

  @override
  String get servingsLabel => 'Racións';

  @override
  String get minOneServing => 'Mínimo 1';

  @override
  String get prepMinLabel => 'Prep (min)';

  @override
  String get cookMinLabel => 'Cocción (min)';

  @override
  String get tagsSection => 'Etiquetas';

  @override
  String get customTagLabel => 'Etiqueta personalizada';

  @override
  String get clearAllTags => 'Quitar todas';

  @override
  String get stepsSection => 'Pasos';

  @override
  String get tipsLabel => 'Consellos';

  @override
  String get tipsHint => 'Trucos, variacións ou notas útiles';

  @override
  String get visibleInExploreShort =>
      'Visible para todos os usuarios en Explorar';

  @override
  String get addIngredient => 'Engadir ingrediente';

  @override
  String get addStep => 'Engadir paso';

  @override
  String stepLabel(int number) {
    return 'Paso $number';
  }

  @override
  String get optionalStepPrefix => 'Opcional:';

  @override
  String get checkingImage => 'Comprobando imaxe...';

  @override
  String get choosePhoto => 'Elixir foto';

  @override
  String get caloriesKcal => 'Calorías (kcal)';

  @override
  String get proteinG => 'Proteínas (g)';

  @override
  String get carbohydratesG => 'Hidratos de carbono (g)';

  @override
  String get fatG => 'Graxas (g)';

  @override
  String get fiberG => 'Fibra (g)';

  @override
  String get householdLoadError =>
      'Non se puido cargar o teu fogar. Téntao de novo.';

  @override
  String get ingredientLabel => 'Ingrediente';

  @override
  String get removeIngredientTooltip => 'Eliminar ingrediente';

  @override
  String get quantityLabel => 'Cantidade';

  @override
  String get enterValidNumber => 'Introduce un número válido';

  @override
  String get unitLabel => 'Unidade';

  @override
  String get customUnitLabel => 'Unidade personalizada';

  @override
  String get categoryLabel => 'Categoría';

  @override
  String get toTaste => 'Ao gusto';

  @override
  String get toTasteShoppingHint =>
      'Non se engade á lista da compra (p. ex. sal, piemento)';

  @override
  String get optionalIngredientHint =>
      'Podes incluílo ou excluílo na ficha da receita';

  @override
  String get clearTags => 'Limpar';

  @override
  String get cookingGlossaryTitle => 'Glosario culinario';

  @override
  String get addTermTooltip => 'Engadir termo';

  @override
  String get newGlossaryEntry => 'Nova entrada';

  @override
  String get termLabel => 'Termo';

  @override
  String get enterTerm => 'Introduce un termo';

  @override
  String get definitionLabel => 'Definición';

  @override
  String get enterDefinition => 'Introduce unha definición';

  @override
  String get duplicateGlossaryTerm => 'Ese termo xa existe no glosario';

  @override
  String get searchTermOrDefinition => 'Buscar termo ou definición';

  @override
  String get noGlossaryEntries => 'Non hai entradas no glosario';

  @override
  String get noGlossaryTermsFound => 'Non se atoparon termos';

  @override
  String get deleteEntryTooltip => 'Eliminar entrada';

  @override
  String get deleteGlossaryEntryTitle => 'Eliminar entrada';

  @override
  String deleteGlossaryEntryConfirm(String term) {
    return 'Queres eliminar \"$term\" do glosario?';
  }

  @override
  String get autoTranslatedBadge => 'Traducido automaticamente';

  @override
  String get viewOriginal => 'Ver orixinal';

  @override
  String get viewTranslation => 'Ver tradución';

  @override
  String get translatingRecipe => 'Traducindo receita...';

  @override
  String get translationFailed => 'Non se puido traducir esta receita';

  @override
  String get plannerTitle => 'Planificador';

  @override
  String get sharePlannerTooltip => 'Compartir planificador';

  @override
  String get copyPlannerTooltip => 'Copiar planificador';

  @override
  String get plannerCopied => 'Planificador copiado ao portapapeis';

  @override
  String get plannerShareLeftoverLabel => 'sobras';

  @override
  String get thisWeek => 'Esta semana';

  @override
  String get today => 'Hoxe';

  @override
  String get plannerMonthPickerTooltip => 'Seleccionar mes';

  @override
  String get plannerPlannedDayLegend => 'Día con receitas planificadas';

  @override
  String get previousMonthTooltip => 'Mes anterior';

  @override
  String get nextMonthTooltip => 'Mes seguinte';

  @override
  String get showRecipeBookTooltip => 'Mostrar receitar';

  @override
  String get removeMealTitle => 'Quitar comida';

  @override
  String removeMealConfirm(String title) {
    return 'Quitar \"$title\" do planificador?';
  }

  @override
  String get dropHere => 'Soltar aquí';

  @override
  String get dragOrTap => 'Arrastra ou pulsa';

  @override
  String get servingsTitle => 'Racións';

  @override
  String get servingsCountLabel => 'Número de racións';

  @override
  String get addTextTitle => 'Engadir texto';

  @override
  String get mealNameLabel => 'Nome (p. ex. Pedido a domicilio)';

  @override
  String get enterMealName => 'Escribe un nome para a comida';

  @override
  String get fewerServingsTooltip => 'Menos racións';

  @override
  String get moreServingsTooltip => 'Máis racións';

  @override
  String get leftovers => 'Son sobras';

  @override
  String get leftoversShoppingHint =>
      'Non se engadirán ingredientes á lista da compra';

  @override
  String get pastMealPlanTitle => 'Comida pasada';

  @override
  String get pastMealPlanMessage =>
      'Estás a planificar unha comida dun día xa pasado. Os ingredientes non se engadirán á lista da compra.';

  @override
  String get recipeBookPanel => 'Receitar';

  @override
  String get closeTooltip => 'Pechar';

  @override
  String get searchHint => 'Buscar...';

  @override
  String get noResults => 'Sen resultados';

  @override
  String get noRecipesCreateInBook => 'Non tes receitas. Créaas no receitar.';

  @override
  String get chooseRecipe => 'Elixir receita';

  @override
  String get searchRecipeHint => 'Buscar receita...';

  @override
  String get addFreeText => 'Engadir texto libre';

  @override
  String get noRecipeExample => 'Sen receita (p. ex. pedido, fóra, etc.)';

  @override
  String get cookingPreferencesTitle => 'Preferencias de cocina';

  @override
  String get cookingPreferencesSubtitle =>
      'Estas preferencias personalizan el asistente de recetas';

  @override
  String get cookingPreferencesQuizTitle => 'Tus preferencias de cocina';

  @override
  String get cookingPreferencesQuizSkip => 'Omitir por ahora';

  @override
  String get cookingPreferencesQuizNext => 'Siguiente';

  @override
  String get cookingPreferencesQuizFinish => 'Guardar y continuar';

  @override
  String get cookingPreferencesStepAllergies => 'Alergias e intolerancias';

  @override
  String get cookingPreferencesStepOils => 'Aceites que usas';

  @override
  String get cookingPreferencesStepDiet => 'Patrón alimentario';

  @override
  String get cookingPreferencesStepExtras => 'Preferencias extra';

  @override
  String get preferredOilLabel => 'Aceite habitual';

  @override
  String get fryingOilLabel => 'Aceite para freír';

  @override
  String get sameAsPreferredOil => 'Igual que el habitual';

  @override
  String get oilEvoo => 'Aceite de oliva virgen extra';

  @override
  String get oilOlive => 'Aceite de oliva';

  @override
  String get oilSunflower => 'Aceite de girasol';

  @override
  String get oilCoconut => 'Aceite de coco';

  @override
  String get oilSeed => 'Aceite de semillas';

  @override
  String get oilOther => 'Otro';

  @override
  String get oilOtherHint => 'p. ej. aceite de sésamo';

  @override
  String get oilOtherInvalid => 'Introduce un nombre de aceite válido y corto';

  @override
  String get dietPatternLabel => 'Patrón alimentario';

  @override
  String get dietOmnivore => 'Omnívoro';

  @override
  String get dietVegetarian => 'Vegetariano';

  @override
  String get dietVegan => 'Vegano';

  @override
  String get dietPescatarian => 'Pescetariano';

  @override
  String get dislikedIngredientsLabel => 'Ingredientes que no te gustan';

  @override
  String get dislikedIngredientsHint =>
      'Añade ingredientes a evitar (no son alergias)';

  @override
  String get dislikedIngredientAdd => 'Añadir ingrediente';

  @override
  String get dislikedIngredientDialogTitle => 'Ingrediente a evitar';

  @override
  String get dislikedIngredientInvalid =>
      'Introduce un nombre de ingrediente corto';

  @override
  String get dislikedIngredientLimitReached =>
      'Puedes añadir hasta 20 ingredientes';

  @override
  String get spiceLevelLabel => 'Nivel de picante';

  @override
  String get spiceNone => 'Sin picante';

  @override
  String get spiceMild => 'Suave';

  @override
  String get spiceMedium => 'Medio';

  @override
  String get spiceHot => 'Fuerte';

  @override
  String get defaultServingsLabel => 'Raciones por defecto';

  @override
  String get clearListTitle => 'Limpar lista';

  @override
  String get clearListConfirm =>
      'Eliminar todos os elementos da lista da compra?';

  @override
  String get clearCheckedTitle => 'Limpar marcados';

  @override
  String get clearCheckedConfirm =>
      'Eliminar só os elementos marcados da lista da compra?';

  @override
  String get clearCheckedItems => 'Limpar marcados';

  @override
  String get clearAllItems => 'Limpar todo';

  @override
  String get shareListNothingToShare =>
      'Non hai elementos sen marcar para compartir';

  @override
  String get shoppingListTitle => 'Lista da compra';

  @override
  String get shareListTooltip => 'Compartir lista';

  @override
  String get shareRecipeTooltip => 'Compartir receita';

  @override
  String shareRecipeMessage(String title, String url) {
    return '$url\n\nMira esta receita en Böl: $title';
  }

  @override
  String get shareLinkExpired => 'Esta ligazón caducou';

  @override
  String get shareLinkInvalid => 'Esta ligazón non é válida';

  @override
  String get revokeShareLink => 'Revogar enlace de compartir';

  @override
  String get revokeShareLinkConfirm =>
      'Isto invalidará o enlace privado actual. Quen teña o enlace xa non poderá abrir esta receita.';

  @override
  String get revoke => 'Revogar';

  @override
  String get shareLinkRevoked => 'Enlace revogado';

  @override
  String get noActiveShareLink => 'Non hai ningún enlace activo para revogar';

  @override
  String get clearListTooltip => 'Limpar lista';

  @override
  String shoppingListLoadError(String error) {
    return 'Non se puido cargar a lista: $error';
  }

  @override
  String get shoppingListEmpty => 'A túa lista está baleira';

  @override
  String get shoppingListEmptyHint =>
      'Engade receitas ao planificador ou elementos manualmente co botón +.';

  @override
  String get addItemTooltip => 'Engadir elemento';

  @override
  String get deleteItemTitle => 'Eliminar elemento';

  @override
  String deleteItemConfirm(String name) {
    return 'Eliminar «$name» da lista?';
  }

  @override
  String get editItem => 'Editar elemento';

  @override
  String get addItem => 'Engadir elemento';

  @override
  String get nameRequired => 'O nome é obrigatorio';

  @override
  String get othersCategory => 'Outros';

  @override
  String get feedTitle => 'Seguidos';

  @override
  String get mostRecent => 'Máis recentes';

  @override
  String sortedBy(String label) {
    return 'Ordenado por: $label';
  }

  @override
  String get noRecipesWithTags => 'Sen receitas con estas etiquetas';

  @override
  String get feedEmpty => 'Non hai receitas de quen segues';

  @override
  String get tryOtherTags => 'Proba con outras etiquetas ou quita o filtro.';

  @override
  String get followUsersHint =>
      'Segue a outros usuarios desde os seus perfís para ver as súas receitas públicas aquí.';

  @override
  String get exploreTitle => 'Explorar';

  @override
  String get feedTooltip => 'Seguidos';

  @override
  String get searchPublicRecipes => 'Buscar receitas públicas';

  @override
  String get recent => 'Recentes';

  @override
  String get topRated => 'Mellor valoradas';

  @override
  String get noPublicRecipesYet => 'Aínda non hai receitas públicas';

  @override
  String get publishToExploreHint =>
      'Publica unha receita desde o teu receitar para que outros a descubran.';

  @override
  String get publicProfileTitle => 'Perfil público';

  @override
  String publicRecipesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count receitas públicas',
      one: '1 receita pública',
    );
    return '$_temp0';
  }

  @override
  String get unfollow => 'Deixar de seguir';

  @override
  String get follow => 'Seguir';

  @override
  String get noPublicRecipes => 'Sen receitas públicas';

  @override
  String get recipeSavedToBook => 'Receita gardada no teu receitar';

  @override
  String get saveToMyRecipeBookTooltip => 'Gardar no meu receitar';

  @override
  String get recipeCreatedBy => 'Receita creada por';

  @override
  String get recipeCreatedByName => 'Creada por';

  @override
  String get you => 'ti';

  @override
  String get yourRating => 'A túa valoración';

  @override
  String get optionalIngredientSuffix => '(opcional)';

  @override
  String get saveToMyRecipeBook => 'Gardar no meu receitar';

  @override
  String get optionalIngredientsTitle => 'Ingredientes opcionais';

  @override
  String get optionalIngredientsMessage =>
      'Esta receita contén ingredientes opcionais. Engádeos ou elimínaos na túa receita.';

  @override
  String get editRecipe => 'Editar receita';

  @override
  String get inviteCodeCopied => 'Código copiado ao portapapeis';

  @override
  String get regenerateCodeTitle => 'Rexenerar código';

  @override
  String get regenerateCodeMessage =>
      'O código anterior deixará de funcionar. Queres xerar un novo?';

  @override
  String get regenerate => 'Rexenerar';

  @override
  String get codeRegenerated => 'Código rexenerado';

  @override
  String get kickMemberTitle => 'Expulsar membro';

  @override
  String kickMemberConfirm(String username) {
    return 'Expulsar a $username do fogar?';
  }

  @override
  String get kick => 'Expulsar';

  @override
  String get leaveHouseholdTitle => 'Abandonar fogar';

  @override
  String get leaveHouseholdMessage =>
      'Copiarase o planificador e a lista do fogar ao teu modo individual (a semana actual e as futuras). Continuar?';

  @override
  String get leave => 'Abandonar';

  @override
  String get myHouseholdTitle => 'O meu fogar';

  @override
  String get inviteCode => 'Código de invitación';

  @override
  String get inviteViaWhatsApp => 'Convidar por WhatsApp';

  @override
  String inviteWhatsAppHouseholdMessage(String appName, String url) {
    return 'Ola! Únete ao meu fogar en $appName:\n$url';
  }

  @override
  String get copyTooltip => 'Copiar';

  @override
  String get members => 'Membros';

  @override
  String get leaveHousehold => 'Abandonar fogar';

  @override
  String get noSharedHousehold => 'Sen fogar compartido';

  @override
  String get individualModeDescription =>
      'En modo individual usas o teu propio planificador e lista da compra. Crea un fogar ou únete cun código para compartilos con outros.';

  @override
  String get createHousehold => 'Crear fogar';

  @override
  String get joinWithCode => 'Unirse con código';

  @override
  String currentUserSuffix(String username) {
    return '$username (ti)';
  }

  @override
  String get admin => 'Administrador';

  @override
  String get member => 'Membro';

  @override
  String get joinHouseholdTitle => 'Unirse a un fogar';

  @override
  String get joinCodeInstructions =>
      'Introduce o código de 6 ou 8 caracteres que che compartiu un membro do fogar.';

  @override
  String get invalidInviteCode => 'Código de invitación non válido';

  @override
  String get alreadyMember => 'Xa pertences a este fogar';

  @override
  String get tooManyAttempts =>
      'Demasiados intentos. Téntao de novo nuns minutos.';

  @override
  String get pleaseWaitMoment => 'Espera un momento antes de tentar de novo.';

  @override
  String get genericErrorMessage => 'Algo saíu mal. Téntao de novo.';

  @override
  String get codeMustBeSixOrEightChars => 'O código debe ter 6 ou 8 caracteres';

  @override
  String get join => 'Unirse';

  @override
  String get createHouseholdDescription =>
      'Ponlle un nome ao teu fogar compartido. Poderás invitar a outros membros cun código.';

  @override
  String get householdNameLabel => 'Nome do fogar';

  @override
  String get enterName => 'Introduce un nome';

  @override
  String get signOutTitle => 'Pechar sesión';

  @override
  String get signOutConfirm => 'Seguro que queres pechar sesión?';

  @override
  String get profileTitle => 'Perfil';

  @override
  String get defaultUsername => 'Usuario';

  @override
  String get individualModeNoHousehold => 'Modo individual (sen fogar)';

  @override
  String get darkMode => 'Modo escuro';

  @override
  String get editProfile => 'Editar perfil';

  @override
  String get myHousehold => 'O meu fogar';

  @override
  String get createOrJoinHousehold => 'Crear ou unirse a un fogar';

  @override
  String get termsAndConditions => 'Termos e Condicións';

  @override
  String get privacyPolicy => 'Política de Privacidade';

  @override
  String get rateYourApp => 'Valora a app';

  @override
  String get rateYourAppSubtitle => 'Deixa unha reseña na tenda';

  @override
  String get rateAppUnavailable =>
      'A valoración non está dispoñible neste dispositivo agora mesmo.';

  @override
  String get sendFeedback => 'Enviar feedback';

  @override
  String get adminControlPanel => 'Panel de control';

  @override
  String get adminFeedbackTitle => 'Feedback';

  @override
  String get feedbackWhatAbout => 'Que queres contarnos?';

  @override
  String get feedbackCategoryIssue => 'Problema ou erro';

  @override
  String get feedbackCategoryFeature => 'Suxestión de función';

  @override
  String get feedbackCategoryOther => 'Outro';

  @override
  String get feedbackTypeLabel => 'Tipo';

  @override
  String get feedbackYourMessage => 'A túa mensaxe';

  @override
  String get feedbackMessageHint =>
      'Describe o problema ou a túa idea co maior detalle posible…';

  @override
  String get feedbackMinCharsHint => 'Mínimo 10 caracteres';

  @override
  String get feedbackMessageTooShort =>
      'A mensaxe debe ter polo menos 10 caracteres.';

  @override
  String get feedbackSentSuccess =>
      'Grazas pola túa mensaxe. Revisarémola para mellorar a app.';

  @override
  String get feedbackSendError =>
      'Non se puido enviar o feedback. Téntao de novo.';

  @override
  String get feedbackCategoryFilter => 'Categoría';

  @override
  String get feedbackStatusFilter => 'Estado';

  @override
  String get feedbackFilterAll => 'Todos';

  @override
  String get feedbackStatusPending => 'Pendente';

  @override
  String get feedbackStatusResolved => 'Resolto';

  @override
  String get feedbackStatusIgnored => 'Ignorado';

  @override
  String get feedbackMarkResolved => 'Marcar como resolto';

  @override
  String get feedbackMarkIgnored => 'Marcar como ignorado';

  @override
  String get feedbackMarkedResolved => 'Feedback marcado como resolto.';

  @override
  String get feedbackMarkedIgnored => 'Feedback marcado como ignorado.';

  @override
  String get feedbackStatusUpdateError =>
      'Non se puido actualizar o estado do feedback.';

  @override
  String get adminFeedbackEmpty => 'Non hai feedback con estes filtros.';

  @override
  String get adminFeedbackLoadError => 'Non se puido cargar o feedback.';

  @override
  String get back => 'Atrás';

  @override
  String get send => 'Enviar';

  @override
  String get signOut => 'Pechar sesión';

  @override
  String get deleteAccount => 'Eliminar conta';

  @override
  String get deleteAccountConfirmTitle => 'Eliminar conta?';

  @override
  String get deleteAccountConfirmMessage =>
      'Esta acción é permanente. Borraranse o teu perfil, receitas, planificador persoal e listas asociadas.';

  @override
  String get deletePermanently => 'Eliminar definitivamente';

  @override
  String get gdprRightToErasure => 'Dereito de supresión (RXPD)';

  @override
  String get deleteAccountBulletsIntro =>
      'Ao eliminar a túa conta borraranse permanentemente:';

  @override
  String get deleteBulletProfile => 'O teu perfil e avatar';

  @override
  String get deleteBulletRecipes => 'Todas as túas receitas e imaxes asociadas';

  @override
  String get deleteBulletPlans =>
      'Os teus plans e listas da compra en modo individual';

  @override
  String get deleteBulletMembership => 'A túa pertenza a fogares compartidos';

  @override
  String get soleAdminWarning =>
      'Se es o único administrador dun fogar con outros membros, debes transferir o rol de administrador ou pedir aos membros que abandonen o fogar antes de eliminar a conta.';

  @override
  String get deleteAcknowledgement =>
      'Entendo que esta acción é irreversible e desexo eliminar a miña conta.';

  @override
  String get typeDeleteToConfirm => 'Escribe ELIMINAR para confirmar';

  @override
  String accountEmail(String email) {
    return 'Conta: $email';
  }

  @override
  String get deleteMyAccount => 'Eliminar a miña conta';

  @override
  String get gallery => 'Galería';

  @override
  String get camera => 'Cámara';

  @override
  String get changePhoto => 'Cambiar foto';

  @override
  String get removeProfilePhoto => 'Eliminar foto';

  @override
  String get couldNotOpenDocument => 'Non se puido abrir o documento';

  @override
  String get openInBrowser => 'Abrir no navegador';

  @override
  String get noConnection => 'Sen conexión';

  @override
  String get offlineModeTitle => 'Modo sen conexión';

  @override
  String get offlineHouseholdMessage =>
      'Estás sen conexión. Podes consultar a última versión gardada do teu receitar, planificador e lista da compra, pero a edición non está dispoñible en modo fogar sen conexión. Explorar tampouco está dispoñible.';

  @override
  String get offlineIndividualMessage =>
      'Estás sen conexión. Podes consultar e editar o teu receitar, planificador e lista da compra; os cambios sincronizaranse ao recuperar a conexión. A foto de receitas e a lapela Explorar non están dispoñibles sen conexión.';

  @override
  String get imageNotAllowedTitle => 'Imaxe non permitida';

  @override
  String get imageNotAllowedMessage =>
      'A imaxe seleccionada contén contido adulto ou explícito que non está permitido. Elixe outra imaxe.';

  @override
  String get imageCheckFailedTitle => 'Non se puido comprobar a imaxe';

  @override
  String get imageCheckFailedRetry =>
      'Non se puido comprobar a imaxe. Téntao de novo.';

  @override
  String get mealBreakfast => 'Almorzo';

  @override
  String get mealLunch => 'Comida';

  @override
  String get mealDinner => 'Ceá';

  @override
  String get dayMon => 'Lun';

  @override
  String get dayTue => 'Mar';

  @override
  String get dayWed => 'Mér';

  @override
  String get dayThu => 'Xov';

  @override
  String get dayFri => 'Ven';

  @override
  String get daySat => 'Sáb';

  @override
  String get daySun => 'Dom';

  @override
  String get categoryMeatFish => 'Carnes e peixes';

  @override
  String get categoryVegetables => 'Verduras';

  @override
  String get categoryFruits => 'Froitas';

  @override
  String get categoryDairy => 'Lácteos';

  @override
  String get categoryGrains => 'Cereais';

  @override
  String get categoryLegumes => 'Legumes';

  @override
  String get categorySpices => 'Especias';

  @override
  String get categoryOilsVinegars => 'Aceites e vinagres';

  @override
  String get categoryCanned => 'Conservas';

  @override
  String get categoryNuts => 'Froitos secos';

  @override
  String get categoryBeverages => 'Bebidas';

  @override
  String get categoryBaking => 'Repostería';

  @override
  String get categoryFrozen => 'Conxelados';

  @override
  String get categorySauces => 'Salsas e condimentos';

  @override
  String get categoryOther => 'Outros';

  @override
  String get unitCustomOption => 'Outra';

  @override
  String get unitCount => 'unidade';

  @override
  String get unitPinch => 'pitada';

  @override
  String get unitTeaspoon => 'culleradiña';

  @override
  String get unitTablespoon => 'cullerada';

  @override
  String get unitGlass => 'vaso';

  @override
  String get unitCup => 'cunca';

  @override
  String get unitHandful => 'puñado';

  @override
  String get unitLeaf => 'folla';

  @override
  String get unitClove => 'dente';

  @override
  String get unitSplash => 'chorro';

  @override
  String get unitSlice => 'rebanda';

  @override
  String get unitSprig => 'rama';

  @override
  String get unitPiece => 'anaco';

  @override
  String get unitFillet => 'filete';

  @override
  String get unitRound => 'rolda';

  @override
  String get unitCan => 'lata';

  @override
  String get unitJar => 'bote';

  @override
  String get unitPackage => 'paquete';

  @override
  String get unitSachet => 'sobre';

  @override
  String get tagStarter => 'entrante';

  @override
  String get tagMainCourse => 'prato principal';

  @override
  String get tagDessert => 'sobremesa';

  @override
  String get tagBreakfast => 'almorzo';

  @override
  String get tagAppetizer => 'aperitivo';

  @override
  String get tagSoup => 'sopa';

  @override
  String get tagSalad => 'ensalada';

  @override
  String get tagSideDish => 'acompañamento';

  @override
  String get tagVegetarian => 'vegetariana';

  @override
  String get tagVegan => 'vegano';

  @override
  String get tagPescatarian => 'pescetariana';

  @override
  String get tagGlutenFree => 'sen glute';

  @override
  String get tagLactoseFree => 'sen lactosa';

  @override
  String get tagDairyFree => 'sen lácteos';

  @override
  String get tagEggFree => 'sen ovo';

  @override
  String get tagNutFree => 'sen froitos secos';

  @override
  String get tagPeanutFree => 'sen cacahuetes';

  @override
  String get tagSoyFree => 'sen soia';

  @override
  String get tagFishFree => 'sen peixe';

  @override
  String get tagShellfishFree => 'sen marisco';

  @override
  String get tagSugarFree => 'sen azúcar';

  @override
  String get tagHighProtein => 'alto en proteínas';

  @override
  String get tagLowCalorie => 'baixa en calorías';

  @override
  String get tagLowCarb => 'baixa en hidratos';

  @override
  String get tagHighFiber => 'alta en fibra';

  @override
  String get tagHealthy => 'saudable';

  @override
  String get tagSpanish => 'española';

  @override
  String get tagItalian => 'italiana';

  @override
  String get tagAsian => 'asiática';

  @override
  String get tagMexican => 'mexicana';

  @override
  String get tagIndian => 'india';

  @override
  String get tagQuick => 'rápida';

  @override
  String get tagBudget => 'económica';

  @override
  String get tagBatchCooking => 'batch cooking';

  @override
  String get tagFreezerFriendly => 'para conxelar';

  @override
  String get tagNoOven => 'sen forno';

  @override
  String get tagSpicy => 'picante';

  @override
  String get tagKidFriendly => 'para nenos';

  @override
  String get onboardingSkip => 'Omitir';

  @override
  String get onboardingNext => 'Seguinte';

  @override
  String get onboardingPrevious => 'Anterior';

  @override
  String get onboardingFinish => 'Finalizar';

  @override
  String get onboardingStep0Title => 'Benvido/a a Böl!';

  @override
  String get onboardingStep0Body =>
      'Amosámosche como funciona a app nun minuto. Podes omitir este tutorial cando queiras.';

  @override
  String get onboardingStep1Title => 'Planificador semanal';

  @override
  String get onboardingStep1Body =>
      'Ves todos os días coas súas comidas. As frechas ‹ › cambian de semana. O día de hoxe aparece resaltado en verde.';

  @override
  String get onboardingStep2Title => 'Engade comidas ao plan';

  @override
  String get onboardingStep2Body =>
      'Toca un espazo baleiro para asignar unha receita. Tamén podes premer a icona de libro para abrir o receitar lateral e arrastrar receitas directamente ao día.';

  @override
  String get onboardingStep3Title => 'O teu receitar';

  @override
  String get onboardingStep3Body =>
      'Todas as túas receitas dunha ollada. A lupa busca por nome e a icona de libro abre o glosario culinario.';

  @override
  String get onboardingStep4Title => 'Crea unha receita';

  @override
  String get onboardingStep4Body =>
      'O botón + abre o formulario: foto, ingredientes con cantidades, pasos de elaboración, nutrición e etiquetas. Podes publicala para que outros a descubran.';

  @override
  String get onboardingStep5Title => 'Lista da compra';

  @override
  String get onboardingStep5Body =>
      'Cando planificas comidas, os ingredientes aparecen aquí automaticamente agrupados por categoría. Marca os ítems ao compralos.';

  @override
  String get onboardingStep6Title => 'Engade ingredientes';

  @override
  String get onboardingStep6Body =>
      'Preme o botón + para engadir ingredientes manualmente á túa lista da compra.';

  @override
  String get onboardingStep7Title => 'Comparte a túa lista';

  @override
  String get onboardingStep7Body =>
      'A icona de compartir xera un texto listo para enviar por WhatsApp ou outras apps.';

  @override
  String get onboardingStep8Title => 'Descobre a comunidade';

  @override
  String get onboardingStep8Body =>
      'Busca receitas doutros usuarios por nome ou etiquetas. Valóraas e gárdalas no teu receitar.';

  @override
  String get onboardingStep9Title => 'Os teus cociñeiros seguidos';

  @override
  String get onboardingStep9Body =>
      'Segue aos teus cociñeiros favoritos desde o seu perfil e consulta as súas últimas receitas premendo o botón de Seguidos.';

  @override
  String get onboardingStep10Title => 'O teu perfil, preferencias e fogar';

  @override
  String get onboardingStep10Body =>
      'Edita o teu nome e foto, configura as túas alerxias e intolerancias e personaliza as túas preferencias de cociña para que o asistente de receitas se adapte a ti. Na sección O meu fogar podes planificar coa túa familia en tempo real. Desde aquí tamén cambias o idioma e o modo escuro.';

  @override
  String get createRecipeOptionsTitle => 'Crear receita';

  @override
  String get createRecipeManual => 'Crear manualmente';

  @override
  String get createRecipeManualSubtitle =>
      'Enche ti mesmo todos os campos da receita';

  @override
  String get createRecipeWithAssistant => 'Dita ao asistente';

  @override
  String get createRecipeWithAssistantSubtitle =>
      'Describe o prato en voz alta ou por escrito e o asistente elaborará a ficha';

  @override
  String get recipeAssistantTitle => 'Asistente de receitas';

  @override
  String get recipeAssistantDescription =>
      'Dime o que che apetece, o que tes na neveira ou pega unha receita. Preme o micrófono para ditar.';

  @override
  String get recipeAssistantPromptHint =>
      'Ex.: tortilla de patacas para 4 persoas con cebola...';

  @override
  String get recipeAssistantImagePromptHint =>
      'Indica ao asistente que facer coa foto (ex.: recrear este prato, extraer a receita...)';

  @override
  String get recipeAssistantSameRecipePhotosHint =>
      'Se anexas varias fotos, que sexan da mesma receita.';

  @override
  String get recipeAssistantListening => 'Escoitando…';

  @override
  String get recipeAssistantDictate => 'Ditar';

  @override
  String get recipeAssistantStopDictation => 'Parar o ditado';

  @override
  String get recipeAssistantSpeechUnavailable =>
      'O recoñecemento de voz non está dispoñible. Actívao en Axustes ou escribe a túa petición.';

  @override
  String get recipeAssistantSpeechFailed =>
      'Non se puido recoñecer a voz. Téntao de novo ou escribe a túa petición.';

  @override
  String get recipeAssistantGenerate => 'Xerar receita';

  @override
  String get recipeAssistantGenerating => 'Xerando...';

  @override
  String get recipeAssistantBlockingRecipe =>
      'O asistente está elaborando a túa receita…';

  @override
  String get recipeAssistantBlockingNutrition =>
      'Calculando a información nutricional…';

  @override
  String get recipeAssistantBlockingTags => 'Elixindo etiquetas…';

  @override
  String get recipeAssistantNotRecipeRequest =>
      'Só podo axudarte a elaborar receitas. Describe un prato ou unha receita.';

  @override
  String get recipeAssistantRateLimited =>
      'Límite de uso acadado. Téntao de novo máis tarde.';

  @override
  String get recipeAssistantFailed =>
      'Non se puido xerar a resposta. Téntao de novo.';

  @override
  String get recipeAssistantOffline =>
      'Requírese conexión a internet para usar o asistente.';

  @override
  String get recipeAssistantNotConfigured =>
      'O asistente aínda non está configurado.';

  @override
  String get recipeAssistantTimeout =>
      'A solicitude tardou demasiado. Téntao de novo.';

  @override
  String get recipeAssistantPromptTooLong =>
      'A descrición da receita non pode superar os 3.000 caracteres.';

  @override
  String get recipeAssistantMissingInput =>
      'Escribe unha descrición ou anexa unha foto da receita.';

  @override
  String get recipeAssistantImageTooLarge =>
      'A imaxe é demasiado grande. Proba con outra foto ou fai unha nova.';

  @override
  String get recipeAssistantInvalidImage =>
      'Non se puido usar esa imaxe. Proba con outra foto.';

  @override
  String get recipeAssistantDailyLimitReached =>
      'Acadaches o límite diario do asistente. Volve mañá.';

  @override
  String get recipeAssistantTooFast =>
      'Agarda un momento antes de volver a usar o asistente.';

  @override
  String get recipeAssistantServiceAtCapacity =>
      'O asistente está saturado neste momento. Téntao máis tarde.';

  @override
  String get recipeAssistantAllergenConflict =>
      'A receita non se pode adaptar para evitar unha das túas substancias restrinxidas.';

  @override
  String get allergenConflictTitle => 'Non se pode crear a receita';

  @override
  String allergenConflictBody(String allergen) {
    return 'Non se pode adaptar a receita para evitar: $allergen.';
  }

  @override
  String get allergenAdjustmentsTitle =>
      'Ingredientes adaptados ás túas alerxias e intolerancias';

  @override
  String get allergenAdjustmentsIntro =>
      'O asistente modificou a receita para evitar o alérxeno ou a intolerancia indicados:';

  @override
  String allergenAdjustmentNote(String allergen) {
    return 'Modificouse a receita para evitar o alérxeno ou a intolerancia: $allergen.';
  }

  @override
  String get allergenConfigureInProfileHint =>
      'Podes configurar as túas alerxias e intolerancias no perfil.';

  @override
  String get allergenSubstanceGluten => 'glute';

  @override
  String get allergenSubstanceLactose => 'lactosa';

  @override
  String get allergenSubstanceDairy => 'lácteos';

  @override
  String get allergenSubstanceEgg => 'ovo';

  @override
  String get allergenSubstanceNuts => 'froitos secos';

  @override
  String get allergenSubstancePeanuts => 'cacahuetes';

  @override
  String get allergenSubstanceSoy => 'soia';

  @override
  String get allergenSubstanceFish => 'peixe';

  @override
  String get allergenSubstanceShellfish => 'marisco';

  @override
  String get allergenSubstanceSugar => 'azucre';

  @override
  String get allergiesSection => 'Alerxias e intolerancias';

  @override
  String get allergiesHint =>
      'O asistente de receitas evitará estes ingredientes ao crear receitas, e preferirá substitutos seguros de supermercado cando o prato se poida adaptar.';

  @override
  String get editAllergies => 'Editar alerxias e intolerancias';

  @override
  String get allergiesNoneConfigured => 'Ningunha configurada';

  @override
  String get addCustomAllergy => 'Engadir alerxia/intolerancia personalizada';

  @override
  String get customAllergyDialogTitle =>
      'Alerxia ou intolerancia personalizada';

  @override
  String get customAllergyHint => 'Ex.: apio, mostaza, sésamo…';

  @override
  String get customAllergyAdd => 'Engadir';

  @override
  String get customAllergyInvalid =>
      'Introduce un nome válido (letras, números, espazos).';

  @override
  String get customAllergyDuplicate => 'Esa alerxia xa está na lista.';

  @override
  String get customAllergyLimitReached =>
      'Podes engadir ata 10 alerxias personalizadas.';

  @override
  String customAllergenFreeLabel(String name) {
    return 'sen $name';
  }

  @override
  String get completeNutritionWithAssistant => 'Completar co asistente';

  @override
  String get completeTagsWithAssistant => 'Completar co asistente';

  @override
  String get dictateIngredients => 'Dictar ingredientes';

  @override
  String get dictateSteps => 'Dictar pasos';

  @override
  String get dictateIngredientsSheetTitle => 'Dicta ou pega ingredientes';

  @override
  String get dictateStepsSheetTitle => 'Dicta ou pega pasos';

  @override
  String get dictateIngredientsHint =>
      'Ex. 4 patacas, 2 ovos, unha chispa de sal…';

  @override
  String get dictateStepsHint => 'Ex. Pela as patacas, fríeas, bate os ovos…';

  @override
  String get dictateConvertWithAssistant => 'Converter co asistente';

  @override
  String get dictateReplaceSection => 'Substituír';

  @override
  String get dictateAppendSection => 'Engadir';

  @override
  String get dictateMergeTitle => 'Como aplicar o resultado?';

  @override
  String get dictateMergeIngredientsMessage =>
      'Esta receita xa ten ingredientes. Substitúimos ou engadimos os novos ao final?';

  @override
  String get dictateMergeStepsMessage =>
      'Esta receita xa ten pasos. Substitúimos ou engadimos os novos ao final?';

  @override
  String get dictateBlockingIngredients => 'Convertendo ingredientes…';

  @override
  String get dictateBlockingSteps => 'Convertendo pasos…';

  @override
  String get dictateMicTooltip => 'Dictar';

  @override
  String get dictateStopMicTooltip => 'Parar ditado';

  @override
  String get recipeAssistantNutritionSaved => 'Ficha nutricional completada';

  @override
  String get cookRecipeButton => 'Cociñar receita';

  @override
  String get continueCookingButton => 'Continuar cociñando';

  @override
  String get checkIngredientsStep => 'Comprobar ingredientes';

  @override
  String stepXofY(int current, int total) {
    return 'Paso $current de $total';
  }

  @override
  String get completeStepButton => 'Completar paso';

  @override
  String get finishCookingButton => 'Rematar';

  @override
  String get cookingPausedLabel => 'Pausada';

  @override
  String get cookingPauseTooltip => 'Pausar';

  @override
  String get cookingResumeTooltip => 'Continuar';

  @override
  String get finishCookingTitle => 'Rematar a receita?';

  @override
  String finishCookingConfirm(String title) {
    return 'Queres deixar de cociñar \"$title\"?';
  }

  @override
  String get cookingFinishedTitle => 'Receita rematada!';

  @override
  String get cookingFinishedMessage => 'Que che aproveite!';

  @override
  String get cookingInProgressTitle => 'Receita en curso';

  @override
  String cookingInProgressMessage(String title) {
    return 'Xa estás a cociñar \"$title\". Comezar unha receita nova?';
  }

  @override
  String get cookingReplaceButton => 'Nova receita';

  @override
  String get previousStep => 'Paso anterior';

  @override
  String get nextStep => 'Paso seguinte';

  @override
  String get minimize => 'Minimizar';

  @override
  String get expandCookingSession => 'Expandir';

  @override
  String get cookingNotificationChannelName => 'Sesión de cociña';

  @override
  String get cookingNotificationChannelDescription =>
      'Sesión de cociña en curso';

  @override
  String get createRecipeHeritageBanner =>
      'Mantén vivas as receitas de familia';

  @override
  String get createRecipeFromPhoto => 'Rescatar receita dunha foto';

  @override
  String get createRecipeFromPhotoSubtitle =>
      'Dun caderno, unha ficha ou un recorte: o asistente transcríbea tal cal';

  @override
  String get photoImportTitle => 'Rescatar unha receita de familia';

  @override
  String get photoImportDescription =>
      'Fai unha foto á receita do caderno, a ficha ou o recorte. Transcribirémola respectando como se escribiu, aínda que sexa a man.';

  @override
  String get photoImportTakePhoto => 'Facer foto';

  @override
  String get photoImportPickPhoto => 'Escoller da galería';

  @override
  String photoImportPagesHint(int count) {
    return 'Se a receita ocupa varias páxinas, engade ata $count fotos.';
  }

  @override
  String get photoImportNoteLabel => 'Nota para o asistente (opcional)';

  @override
  String get photoImportNoteHint => 'Ex.: o «vaso» é dos de auga';

  @override
  String get photoImportTranscribe => 'Transcribir receita';

  @override
  String get photoImportBlocking => 'Lendo a receita con agarimo…';

  @override
  String get recipeOriginTitle => 'Orixe da receita';

  @override
  String get recipeOriginEmpty => 'Toca para escoller a rexión no mapa';

  @override
  String get recipeOriginPickerTitle => 'De onde é a receita?';

  @override
  String get recipeOriginPickerHint =>
      'Toca unha comunidade no mapa ou escóllea na lista.';

  @override
  String get recipeOriginWholeCommunity => 'Toda a comunidade';

  @override
  String get recipeOriginProvinceLabel => 'Provincia (opcional)';

  @override
  String get recipeOriginClear => 'Quitar orixe';

  @override
  String get recipeOriginConfirm => 'Usar esta rexión';

  @override
  String get spainMapSemantics => 'Mapa de España por comunidades autónomas';

  @override
  String get exploreRegionsTitle => 'Receitas por rexión';

  @override
  String exploreRegionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count receitas con orixe',
      one: '1 receita con orixe',
      zero: 'Aínda non hai receitas con orixe. Sé o primeiro!',
    );
    return '$_temp0';
  }

  @override
  String get exploreRegionsTapHint =>
      'Toca o mapa ou escolle comunidades para ver as súas receitas';

  @override
  String get exploreRegionsShowMap => 'Ver mapa';

  @override
  String get exploreRegionsHideMap => 'Ocultar mapa';

  @override
  String get recipeOriginLocalityLabel => 'Pobo ou comarca (opcional)';

  @override
  String get recipeOriginLocalityHint =>
      'Ex.: La Alberca, Valles Pasiegos, Sierra de Cazorla';

  @override
  String get exploreRegionsBackToSpain => 'España';

  @override
  String get exploreRegionsTapProvinceHint =>
      'Toca unha provincia para filtrar';

  @override
  String spainProvinceMapSemantics(String community) {
    return 'Mapa de provincias de $community';
  }

  @override
  String get exploreRegionsFilterChip => 'Seleccionar rexión';

  @override
  String get exploreRegionsClearFilter => 'Quitar filtro';

  @override
  String get exploreRegionsAddFilter => 'Engadir filtro';

  @override
  String get exploreRegionsCommunitiesLabel => 'Comunidades autónomas';

  @override
  String get exploreRegionsPickCommunities => 'Escolle unha ou varias';

  @override
  String get exploreRegionsProvincesLabel => 'Provincias';

  @override
  String get exploreRegionsAllProvinces => 'Todas as provincias';

  @override
  String get exploreRegionsNoRecipes => 'Aínda non hai receitas de aquí';

  @override
  String get exploreCategoriesFilterChip => 'Seleccionar categoría';

  @override
  String get exploreCategoriesTitle => 'Categorías';

  @override
  String get exploreCategoriesApply => 'Aplicar';

  @override
  String get exploreCategoriesEmpty => 'Aínda non hai categorías dispoñibles';

  @override
  String get recipeCategoriesSection => 'Categorías';

  @override
  String get mapZoomInTooltip => 'Achegar';

  @override
  String get mapZoomOutTooltip => 'Afastar';

  @override
  String get mapZoomResetTooltip => 'Restablecer zoom';

  @override
  String get editRecipeWithAssistant => 'Editar receita co asistente';

  @override
  String get editRecipeAssistantTitle => 'Editar receita co asistente';

  @override
  String get editRecipeAssistantDescription =>
      'Escribe ou dicta calquera cambio que queiras facer na receita (título, racións, tempos, orixe, etiquetas, ingredientes, pasos, consellos ou nutrición).';

  @override
  String get editRecipeAssistantHint =>
      'Ex.: cambia a 6 racións, substitúe o leite por bebida de avea, pon orixe Asturias…';

  @override
  String get editRecipeAssistantApply => 'Aplicar cambios';

  @override
  String get editRecipeAssistantBlocking =>
      'O asistente está editando a túa receita…';

  @override
  String get editRecipeAssistantApplied => 'Receita actualizada co asistente';

  @override
  String get editRecipeAssistantUndo => 'Desfacer';

  @override
  String get discardRecipeChangesTitle => 'Descartar os cambios?';

  @override
  String get discardRecipeChangesMessage =>
      'Se saes agora, perderanse os cambios non gardados desta receita.';

  @override
  String get discardRecipeChangesConfirm => 'Descartar';
}
