import 'package:is_action_vocabulary/is_action_vocabulary.dart' show Action;
import 'package:is_outcome_vocabulary/is_outcome_vocabulary.dart';

/// What a tool's code returns for a call: its answer of type [A], that it
/// could not answer, or an action it needs carried out first.
sealed class Result<A> {
  const Result();

  /// This result with [f] applied to its answer once there is one; carries
  /// out nothing.
  Result<B> map<B>(B Function(A answer) f);
}

/// An [Action] the tool needs carried out, and what it does with the
/// outcome. Built by [outcomeOf] or [outputOf]; static, since a constructor
/// cannot take the action's output type as a type parameter.
abstract final class NeedsAction<A> extends Result<A> {
  const NeedsAction._();

  /// [action] needed, with [then] given its [Outcome]: ran, nothing ran, or
  /// stopped partway.
  static NeedsAction<A> outcomeOf<O extends Object, A>(
    Action<O> action, {
    required Result<A> Function(Outcome<O> outcome) then,
  }) => _NeedsAction(action, then);

  /// [action] needed, with [then] given only its output: the tool fails
  /// unless the action ran to the end. The failure says why, on one line,
  /// and what would fix it when the outcome does. It leaves out
  /// [StoppedPartway.done], which [outcomeOf] gives.
  static NeedsAction<A> outputOf<O extends Object, A>(
    Action<O> action, {
    required Result<A> Function(O output) then,
  }) => _NeedsAction(
    action,
    (outcome) => switch (outcome) {
      Ran(:final output) => then(output),
      NothingRan(:final why, :final whatWouldFixIt) => Failed(
        '${_onOneLine(why)}${_fixForModel(whatWouldFixIt)}',
      ),
      StoppedPartway(:final why, :final whatWouldFixIt) => Failed(
        'stopped partway: ${_onOneLine(why)}${_fixForModel(whatWouldFixIt)}',
      ),
    },
  );

  /// The action carried out through [carrier], and the result it leads to.
  Future<Result<A>> next(CarriesOutActions carrier);

  @override
  NeedsAction<B> map<B>(B Function(A answer) f);
}

/// [why] with its line breaks as spaces: it can quote a website, which must
/// not be able to write a line that looks like this package's own.
String _onOneLine(String why) =>
    why.replaceAll(RegExp(r'[\n\v\f\r\u0085\u2028\u2029]+'), ' ');

/// [fix] as a line of its own for the model, empty when the outcome didn't
/// say.
String _fixForModel(WhatWouldFixIt? fix) => switch (fix) {
  null => '',
  WhatWouldFixIt.wait => '\nWhat would fix it: waiting.',
  WhatWouldFixIt.changeSetup =>
    '\nWhat would fix it: a change to the setup it ran under, such as a key '
        'or a permission.',
  WhatWouldFixIt.changeRequest =>
    '\nWhat would fix it: a different request; the same one would fail the '
        'same way.',
};

/// Carries out an action and gives back what became of it; in the agent loop,
/// by proposing it for the airlock to decide.
abstract interface class CarriesOutActions {
  /// [action]'s outcome. It must be the outcome of [action] itself: an
  /// implementation that returns one from elsewhere bypasses the airlock.
  Future<Outcome<O>> carryOut<O extends Object>(Action<O> action);
}

/// A [NeedsAction] of an [Action] giving [O], whose continuation takes [O].
final class _NeedsAction<O extends Object, A> extends NeedsAction<A> {
  const _NeedsAction(this._action, this._then) : super._();

  final Action<O> _action;
  final Result<A> Function(Outcome<O> outcome) _then;

  @override
  Future<Result<A>> next(CarriesOutActions carrier) =>
      carrier.carryOut(_action).then(_then);

  @override
  NeedsAction<B> map<B>(B Function(A answer) f) =>
      _NeedsAction(_action, (outcome) => _then(outcome).map(f));
}

/// The tool's answer. [value] reaches the model as its definition's
/// `Output` writes it out.
final class Done<A> extends Result<A> {
  const Done(this.value);

  final A value;

  @override
  Done<B> map<B>(B Function(A answer) f) => Done(f(value));
}

/// The tool could not answer, because [why]. A [Result] of every tool, since
/// [Never] is a subtype of every type; the model is told [why] as an error.
final class Failed extends Result<Never> {
  const Failed(this.why);

  final String why;

  /// Itself: there is no answer to give [f].
  @override
  Failed map<B>(B Function(Never answer) f) => this;
}
