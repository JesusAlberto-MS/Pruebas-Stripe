defmodule PruebaStripeWeb.PageController do
  use PruebaStripeWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
