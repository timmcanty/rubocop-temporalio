# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Temporalio::WorkflowNoKernelSleep, :config do
  it "flags bare sleep inside a workflow" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          sleep(10)
          ^^^^^^^^^ Use `Temporalio::Workflow.sleep` instead of `sleep(10)` inside a Temporal workflow.
        end
      end
    RUBY

    expect_correction(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          Temporalio::Workflow.sleep(10)
        end
      end
    RUBY
  end

  it "flags Kernel.sleep inside a workflow" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          Kernel.sleep(5)
          ^^^^^^^^^^^^^^^ Use `Temporalio::Workflow.sleep` instead of `Kernel.sleep(5)` inside a Temporal workflow.
        end
      end
    RUBY

    expect_correction(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          Temporalio::Workflow.sleep(5)
        end
      end
    RUBY
  end

  it "does not flag sleep outside a workflow class" do
    expect_no_offenses(<<~RUBY)
      class MyActivity < Temporalio::Activity::Definition
        def execute
          sleep(1)
        end
      end
    RUBY
  end

  it "does not flag sleep in a plain class" do
    expect_no_offenses(<<~RUBY)
      class Foo
        def run
          sleep(1)
        end
      end
    RUBY
  end
end
