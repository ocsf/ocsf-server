defmodule SchemaWeb.ConnCase do
  @moduledoc """
  Provides a fresh connection for requests through the schema server endpoint.
  """

  use ExUnit.CaseTemplate

  using do
    quote do
      import Plug.Conn
      import Phoenix.ConnTest

      @endpoint SchemaWeb.Endpoint
    end
  end

  setup _tags do
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end
end
