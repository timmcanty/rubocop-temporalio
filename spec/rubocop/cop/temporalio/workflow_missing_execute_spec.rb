# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Temporalio::WorkflowMissingExecute, :config do
  it "flags a workflow class with no execute method" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
            ^^^^^^^^^^ Temporal workflow `MyWorkflow` must define an `execute` instance method.
      end
    RUBY
  end

  it "flags a workflow class with a run method instead of execute" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
            ^^^^^^^^^^ Temporal workflow `MyWorkflow` must define an `execute` instance method.
        def run(name); end
      end
    RUBY
  end

  it "does not flag a workflow class that defines execute" do
    expect_no_offenses(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute(name)
        end
      end
    RUBY
  end

  it "does not flag a non-workflow class" do
    expect_no_offenses(<<~RUBY)
      class MyService
        def run
        end
      end
    RUBY
  end

  it "does not flag an activity class" do
    expect_no_offenses(<<~RUBY)
      class MyActivity < Temporalio::Activity::Definition
      end
    RUBY
  end
end
