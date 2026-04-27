# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Temporalio::ActivityMissingExecute, :config do
  it "flags an activity class with no execute method" do
    expect_offense(<<~RUBY)
      class MyActivity < Temporalio::Activity::Definition
            ^^^^^^^^^^ Temporal activity `MyActivity` must define an `execute` instance method.
      end
    RUBY
  end

  it "flags an activity class with a perform method instead of execute" do
    expect_offense(<<~RUBY)
      class MyActivity < Temporalio::Activity::Definition
            ^^^^^^^^^^ Temporal activity `MyActivity` must define an `execute` instance method.
        def perform(args); end
      end
    RUBY
  end

  it "does not flag an activity class that defines execute" do
    expect_no_offenses(<<~RUBY)
      class MyActivity < Temporalio::Activity::Definition
        def execute(args)
        end
      end
    RUBY
  end

  it "does not flag a non-activity class" do
    expect_no_offenses(<<~RUBY)
      class MyService
        def run
        end
      end
    RUBY
  end

  it "does not flag a workflow class" do
    expect_no_offenses(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
      end
    RUBY
  end
end
