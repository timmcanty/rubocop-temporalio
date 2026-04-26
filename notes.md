# rubocop-temporalio: Design Notes

## Gem Structure

Based on the modern RuboCop plugin API (1.72+), the gem should use `lint_roller`. Key layout:

```
rubocop-temporalio/
  rubocop-temporalio.gemspec
  config/
    default.yml              # cop defaults (department: Temporalio/)
  lib/
    rubocop-temporalio.rb    # top-level require — loads everything
    rubocop/
      temporalio.rb          # namespace module
      temporalio/
        version.rb
        plugin.rb            # LintRoller::Plugin subclass
      cop/
        temporalio/
          *.rb               # one file per cop
  test/
    rubocop/
      cop/
        temporalio/
          *_test.rb
```

The gemspec needs `'default_lint_roller_plugin' => 'RuboCop::Temporalio::Plugin'` in metadata, and `lint_roller` as a dependency.

Users add to `.rubocop.yml`:
```yaml
plugins:
  - rubocop-temporalio
```

---

## SDK Classes Cops Need to Recognize

### Base classes (match via `on_class` superclass node)
- `Temporalio::Workflow::Definition` — workflow base
- `Temporalio::Activity::Definition` — activity base
- `Temporalio::Converters::PayloadCodec` — custom codec base

### Workflow-context module (`on_send` receiver)
- `Temporalio::Workflow` — all in-workflow safe calls live here:
  - `execute_activity`, `execute_local_activity`
  - `execute_child_workflow`, `start_child_workflow`
  - `sleep` — correct replacement for `Kernel.sleep`
  - `now` — correct replacement for `Time.now`
  - `random` — correct replacement for `Random`/`rand`
  - `logger` — correct replacement for `Logger.new`
  - `wait_condition`, `all_handlers_finished?`
  - `patched`, `deprecate_patch`

### Workflow DSL decorators (class-level macros, precede a method)
- `workflow_signal`, `workflow_query`, `workflow_update`, `workflow_update_validator`
- `workflow_init`, `workflow_name`, `workflow_dynamic`, `workflow_raw_args`
- `workflow_failure_exception_type`, `workflow_versioning_behavior`

### Activity DSL decorators
- `activity_name`, `activity_executor`, `activity_cancel_raise`
- `activity_dynamic`, `activity_raw_args`

### Error hierarchy
- `Temporalio::Error::ApplicationError` — correct way to intentionally fail a workflow/activity
- `Temporalio::Error::CanceledError` — platform lifecycle; should never be raised by user code
- `Temporalio::Error::Failure` — base for Temporal failures (don't raise manually)

---

## Cops: Priority Matrix

| Cop | Value | Autocorrect? | Difficulty |
|-----|-------|-------------|------------|
| `Temporalio/WorkflowNoKernelSleep` | High | Yes | Low |
| `Temporalio/WorkflowNoTimeNow` | High | Yes | Low |
| `Temporalio/ActivityTimeoutRequired` | High | No | Medium |
| `Temporalio/WorkflowMissingExecute` | Medium | No | Low |
| `Temporalio/ActivityMissingExecute` | Medium | No | Low |
| `Temporalio/NoKeywordArgumentsInExecute` | Medium | No | Low |
| `Temporalio/WorkflowIllegalCall` (broad) | High | Partial | Medium |
| `Temporalio/WorkflowRaiseApplicationError` | Medium | Partial | Medium |
| `Temporalio/NoManualCanceledError` | Medium | No | Low |
| `Temporalio/QueryHandlerNoSideEffects` | Medium | No | Medium |
| `Temporalio/WorkflowNoRandom` | Medium | Partial | Low |
| `Temporalio/PayloadCodecNoMutation` | Low | No | Medium |
| `Temporalio/NoWorkflowVersionSuffix` | Low | No | Low |
| `Temporalio/ActivityHeartbeat` | Low | No | Medium |
| `Temporalio/WaitForHandlersBeforeReturn` | Low | Partial | High |
| `Temporalio/ActivitySingleArgument` | Advisory | No | Low |

---

## Cop Details

### `Temporalio/WorkflowNoKernelSleep` — High value, autocorrectable

`sleep` / `Kernel.sleep` inside a workflow is non-deterministic — it blocks the thread and
bypasses Temporal's timer system.

```ruby
# bad
class MyWorkflow < Temporalio::Workflow::Definition
  def execute
    sleep(10)
  end
end

# good
class MyWorkflow < Temporalio::Workflow::Definition
  def execute
    Temporalio::Workflow.sleep(10)
  end
end
```

Autocorrect: `sleep(n)` → `Temporalio::Workflow.sleep(n)`

---

### `Temporalio/WorkflowNoTimeNow` — High value, autocorrectable

`Time.now` / `DateTime.now` return wall-clock time, which differs across replays.

```ruby
# bad
Time.now
DateTime.now

# good
Temporalio::Workflow.now
```

Autocorrect: `Time.now` → `Temporalio::Workflow.now`

---

### `Temporalio/WorkflowNoRandom` — Medium value, partial autocorrect

`rand`, `Random.rand`, `SecureRandom.*` are non-deterministic.

```ruby
# bad
rand
Random.rand
SecureRandom.uuid

# good
Temporalio::Workflow.random.rand
```

Autocorrect: `rand` / `Random.rand` → `Temporalio::Workflow.random.rand`. No safe autocorrect for `SecureRandom`.

---

### `Temporalio/WorkflowIllegalCall` — High value, broad coverage

The SDK maintains a full list of forbidden calls enforced at runtime via TracePoint.
A static cop can catch many of these at lint time. Forbidden categories:

- **I/O**: `File.*`, `Dir.*`, `IO.read`, `Pathname.*`, `Net::HTTP.*`, `BasicSocket.*`, `Socket.*`, `Resolv.*`, `Tempfile.*`, `Find.*`
- **Threading**: `Thread.new`, `Thread.start`, `Thread.fork`, `Monitor.*`, `Thread::Queue.*`, `Thread::Mutex` (mostly)
- **Process/System**: `Kernel.fork`, `Kernel.exec`, `Kernel.system`, `Kernel.spawn`, `Process.fork`, `Process.exec`, etc.
- **Logging**: `Logger.new` — use `Temporalio::Workflow.logger` instead
- **GC**: `GC.*`
- **Timeout**: `Timeout.*`

This cop is best implemented as a configurable list with known replacements for autocorrect
where possible (sleep, time, random). Everything else is offense-only.

---

### `Temporalio/ActivityTimeoutRequired` — High value, no safe autocorrect

`execute_activity` / `execute_local_activity` must include at least one of:
- `schedule_to_close_timeout:`
- `start_to_close_timeout:`

The SDK raises at runtime if neither is set; this cop catches it statically.

```ruby
# bad
Temporalio::Workflow.execute_activity(MyActivity, args)

# good
Temporalio::Workflow.execute_activity(MyActivity, args, schedule_to_close_timeout: 300)
Temporalio::Workflow.execute_activity(MyActivity, args, start_to_close_timeout: 100)
```

---

### `Temporalio/WorkflowMissingExecute` / `Temporalio/ActivityMissingExecute` — Medium value

Every workflow/activity class must define `execute`. The SDK raises `NotImplementedError`
otherwise. Common mistake: naming it `run`, `call`, or `perform` (Rails/Sidekiq conventions).

```ruby
# bad
class MyActivity < Temporalio::Activity::Definition
  def run(name); end  # wrong method name
end

# good
class MyActivity < Temporalio::Activity::Definition
  def execute(name); end
end
```

---

### `Temporalio/NoKeywordArgumentsInExecute` — Medium value

The SDK explicitly forbids keyword arguments in `execute` for both workflows and activities.
Same restriction applies to signal, query, and update handler methods.

```ruby
# bad
def execute(user_id:, name:); end

# good
def execute(user_id, name); end
# or
def execute(params); end
```

---

### `Temporalio/WorkflowRaiseApplicationError` — Medium value

Raising a non-`ApplicationError` from within a workflow rescue block will NOT fail the workflow —
it just causes a task retry (treated as a bug). Only `Temporalio::Error::ApplicationError`
intentionally fails a workflow.

```ruby
# bad
rescue StandardError
  raise RuntimeError, "something went wrong"

# good
rescue StandardError
  raise Temporalio::Error::ApplicationError, "something went wrong"
```

---

### `Temporalio/NoManualCanceledError` — Medium value

`Temporalio::Error::CanceledError` is a platform lifecycle event raised by the framework.
User code should never raise it manually.

```ruby
# bad
raise Temporalio::Error::CanceledError
```

---

### `Temporalio/QueryHandlerNoSideEffects` — Medium value

Query handlers (decorated with `workflow_query`) must be read-only. Instance variable
assignment inside a query handler is a bug.

```ruby
# bad
workflow_query
def status
  @count += 1  # mutation inside a query
  @count
end

# good
workflow_query
def status
  @count
end
```

---

### `Temporalio/NoWorkflowVersionSuffix` — Low value

Using a version suffix in a workflow class name (e.g., `MyWorkflowV2`) is an anti-pattern.
Use `Temporalio::Workflow.patched` / `deprecate_patch` instead.

```ruby
# bad
class MyWorkflowV2 < Temporalio::Workflow::Definition; end

# good — use Workflow.patched inside the original class
```

---

### `Temporalio/ActivityHeartbeat` — Low value, advisory

Long-running activities should call `heartbeat` regularly so the worker can detect
cancellation and the server can detect worker failure.

```ruby
# advisory: activity execute with no heartbeat call
class MyActivity < Temporalio::Activity::Definition
  def execute
    do_long_work  # no heartbeat — server can't detect worker crash
  end
end

# good
class MyActivity < Temporalio::Activity::Definition
  def execute
    Temporalio::Activity::Context.current.heartbeat
    do_long_work
  end
end
```

This cop should be opt-in (`Enabled: false` by default) since not all activities are long-running.

---

### `Temporalio/PayloadCodecNoMutation` — Low value

`PayloadCodec#encode` and `#decode` must return new payload objects, not mutate existing ones.

```ruby
# bad
def encode(payloads)
  payloads.each { |p| p.data = Base64.encode64(p.data) }
  payloads
end

# good
def encode(payloads)
  payloads.map { |p| Temporalio::Api::Common::V1::Payload.new(data: Base64.encode64(p.data)) }
end
```

---

## Implementation Notes

- Use `on_class` to detect workflow/activity class definitions and set a scope flag.
  Nested class handling will need care (push/pop a stack).
- `RESTRICT_ON_SEND` on send-based cops to avoid traversing unrelated nodes.
- For decorator-aware cops (`workflow_query`, etc.), walk the class body collecting
  decorated method names, then analyze those methods separately.
- The broad `WorkflowIllegalCall` cop should be implemented as a configurable hash
  of `receiver => [methods]` so users can extend or suppress entries.
- Start with the high-value, low-difficulty cops first:
  `WorkflowNoKernelSleep`, `WorkflowNoTimeNow`, `WorkflowMissingExecute`,
  `ActivityMissingExecute`, `NoKeywordArgumentsInExecute`.
