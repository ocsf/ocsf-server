defmodule SchemaWeb.PageControllerTest do
  use SchemaWeb.ConnCase, async: true

  test "the catalog links to Authentication and its User object", %{conn: conn} do
    catalog = conn |> get("/") |> html_response(200)
    assert catalog =~ ~r|href=["']/classes/authentication["']|

    class = conn |> get("/classes/authentication") |> html_response(200)
    assert class =~ ~r|href=["']/objects/user["']|
    refute class =~ ~r|href=["']/objects/cloud["']|

    user = conn |> get("/objects/user") |> html_response(200)
    assert user =~ ~r|href=["']/classes/authentication["']|
  end

  test "the Authentication page shows the selected profile's attributes", %{conn: conn} do
    class = conn |> get("/classes/authentication?profiles=cloud") |> html_response(200)

    assert class =~ ~r|href=["']/objects/cloud["']|
    refute class =~ ~r|href=["']/objects/osint["']|
  end
end
