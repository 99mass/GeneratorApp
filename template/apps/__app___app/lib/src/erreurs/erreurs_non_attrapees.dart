import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Écrit une erreur non attrapée dans le journal : un [message] sans donnée
/// personnelle, et la [pile] d'appels.
typedef JournalDesErreurs = void Function(String message, StackTrace? pile);

/// Le point d'accroche d'un outil de remontée des plantages : il reçoit
/// l'erreur brute et sa pile.
///
/// Aucun outil n'est branché par défaut (Sentry, Crashlytics… à choisir).
/// L'erreur brute peut contenir des données personnelles (un nom ou un
/// matricule dans un message) : l'outil choisi devra les retirer avant
/// tout envoi.
typedef RemonteeDesPlantages = void Function(Object erreur, StackTrace? pile);

/// Journalise les erreurs que rien n'attrape : celles du framework
/// (`FlutterError.onError`) et toutes les autres
/// (`PlatformDispatcher.onError`).
///
/// Le journal ne garde que le type de l'erreur, son origine et la pile :
/// jamais son message, qui peut contenir des données personnelles. Les
/// traitements déjà posés continuent : en debug, Flutter écrit toujours
/// l'erreur dans la console, et une erreur asynchrone revient toujours au
/// moteur, comme avant. [remontee] reçoit chaque erreur, quand un outil
/// sera choisi.
void poserJournalDesErreurs({
  JournalDesErreurs journal = journaliserErreur,
  RemonteeDesPlantages? remontee,
}) {
  final duFramework = FlutterError.onError;
  FlutterError.onError = (details) {
    journal(
      'Erreur non attrapée (${details.library ?? 'Flutter'}) : '
      '${details.exception.runtimeType}',
      details.stack,
    );
    remontee?.call(details.exception, details.stack);
    duFramework?.call(details);
  };

  final plateforme = PlatformDispatcher.instance;
  final dePlateforme = plateforme.onError;
  plateforme.onError = (erreur, pile) {
    journal('Erreur non attrapée (asynchrone) : ${erreur.runtimeType}', pile);
    remontee?.call(erreur, pile);
    // `false` : le moteur la traite comme avant (il l'écrit dans la console).
    return dePlateforme?.call(erreur, pile) ?? false;
  };
}

/// Le journal par défaut : `dart:developer`, lu par les outils de
/// développement (DevTools, la console de l'IDE). Ni `print`, ni fichier.
void journaliserErreur(String message, StackTrace? pile) =>
    developer.log(message, name: '__app__', level: 1000, stackTrace: pile);
