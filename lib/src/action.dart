import 'package:is_agent_loop_entries/is_agent_loop_entries.dart' show Action;
import 'package:is_outcome_vocabulary/is_outcome_vocabulary.dart';

/// What a tool's code returns for a call: its answer, that it could not
/// answer, or that it needs an action carried out before it can. [A] is the
/// type of the answer, the tool's output type.
///
/// A tool holds no driver, touches nothing and proposes nothing. Each action
/// it needs is carried out through [CarriesOutActions], in the agent loop by
/// proposing it for the airlock to decide, and what became of it goes to the
/// tool's continuation. So a tool can describe nothing an [Action] cannot
/// express.
///
/// Not an [Outcome], which is what happened to one action. A [NeedsAction]
/// never reaches the model: [Done]'s value does, written out by the tool's
/// definition, and [Failed]'s reason does, as an error.
sealed class Result<A> {
  const Result();

  /// This result with its answer, once there is one, given to [f].
  ///
  /// Carries out nothing: a [NeedsAction]'s continuation is extended, so
  /// [f] is applied when a later [NeedsAction.next] reaches an answer, and
  /// every action on the way is still carried out. So whoever turns a tool's
  /// answer into what the model is told can do it without carrying out the
  /// actions.
  Result<B> map<B>(B Function(A answer) f);
}

/// The tool cannot answer yet: it needs one [Action] carried out first, and
/// goes on with what became of it.
///
/// The continuation travels with the result, not in the tool, so one tool
/// can serve concurrent calls without keeping state for any of them. It is
/// private: what it is given comes from [next], never from whoever holds the
/// result.
///
/// Typed only by the answer it leads to, [A]. The action's output type stays
/// inside, where [next] uses it, so a switch over a [Result] covers every
/// case with `case NeedsAction()`. Built by [outcomeOf] and [outputOf],
/// static methods rather than constructors because a constructor cannot
/// take the action's output type as a type parameter.
abstract final class NeedsAction<A> extends Result<A> {
  const NeedsAction._();

  /// [action] needed, with [then] given its [Outcome]: ran, nothing ran, or
  /// stopped partway.
  static NeedsAction<A> outcomeOf<O extends Object, A>(
    Action<O> action, {
    required Result<A> Function(Outcome<O> outcome) then,
  }) => _NeedsAction(action, then);

  /// [action] needed, with [then] given only its output: the tool fails
  /// unless the action ran to the end. Stopping partway says so in the
  /// failure, since unlike nothing running, the world has changed.
  static NeedsAction<A> outputOf<O extends Object, A>(
    Action<O> action, {
    required Result<A> Function(O output) then,
  }) => _NeedsAction(
    action,
    (outcome) => switch (outcome) {
      Ran(:final output) => then(output),
      NothingRan(:final why) => Failed(why),
      StoppedPartway(:final why) => Failed('stopped partway: $why'),
    },
  );

  /// The action carried out through [carrier], and the result it leads to.
  Future<Result<A>> next(CarriesOutActions carrier);

  @override
  NeedsAction<B> map<B>(B Function(A answer) f);
}

/// Carries out an action and gives back what became of it: in the agent
/// loop, by proposing it through the logbook for the airlock to decide and
/// a driver to carry out.
abstract interface class CarriesOutActions {
  /// [action] carried out; its outcome once the airlock has decided it and,
  /// if allowed, a driver has carried it out.
  Future<Outcome<O>> carryOut<O extends Object>(Action<O> action);
}

/// A [NeedsAction] of an [Action] giving [O].
///
/// Made only by [NeedsAction.outcomeOf] and [NeedsAction.outputOf], so the
/// continuation takes the action's own output type.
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
