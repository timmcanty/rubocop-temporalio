# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Temporalio::NoWorkflowVersionSuffix, :config do
  it "flags a workflow class with a V2 suffix" do
    expect_offense(<<~RUBY)
      class MyWorkflowV2 < Temporalio::Workflow::Definition
            ^^^^^^^^^^^^ Avoid version suffixes in workflow class names (`MyWorkflowV2`). Use `Temporalio::Workflow.patched` / `deprecate_patch` instead.
      end
    RUBY
  end

  it "flags a workflow class with a Version3 suffix" do
    expect_offense(<<~RUBY)
      class MyWorkflowVersion3 < Temporalio::Workflow::Definition
            ^^^^^^^^^^^^^^^^^^ Avoid version suffixes in workflow class names (`MyWorkflowVersion3`). Use `Temporalio::Workflow.patched` / `deprecate_patch` instead.
      end
    RUBY
  end

  it "does not flag a normal workflow class name" do
    expect_no_offenses(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
      end
    RUBY
  end

  it "does not flag a non-workflow class with a version suffix" do
    expect_no_offenses(<<~RUBY)
      class MyServiceV2
      end
    RUBY
  end
end
