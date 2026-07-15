defmodule PruebaStripeWeb.StripeHandler do
  @moduledoc """
  Processes Stripe webhook events delivered by `Stripe.WebhookPlug`.

  All events that carry a `payment_link` reference (the `checkout.session.*`
  family) are mapped to our local payment links via
  `PruebaStripeWeb.PaymentLinkStore` and broadcast to subscribers on the
  `"payment_links"` Phoenix.PubSub topic so connected LiveViews can update
  their assigns in real time.

  Events that don't carry a direct payment link reference (e.g. raw
  `payment_intent.*` / `invoice.*` from subscription renewals) are
  acknowledged with `:ok` without touching the store — they aren't tied to
  a specific payment link in our model.
  """

  @behaviour Stripe.WebhookHandler

  alias PruebaStripeWeb.PaymentLinkStore

  @pubsub PruebaStripe.PubSub
  @topic "payment_links"

  @impl true
  def handle_event(%Stripe.Event{type: type, data: data}) do
    case map_status(type, data) do
      {link_id, status} when is_binary(link_id) ->
        update_link_status(link_id, status)

      :ignored ->
        :ok
    end
  end

  defp map_status("checkout.session.completed", %{object: session}) do
    status = if session.payment_status == "paid", do: "paid", else: "pending"
    {extract_link_id(session), status}
  end

  defp map_status("checkout.session.async_payment_succeeded", %{object: session}),
    do: {extract_link_id(session), "paid"}

  defp map_status("checkout.session.async_payment_failed", %{object: session}),
    do: {extract_link_id(session), "failed"}

  defp map_status("checkout.session.expired", %{object: session}),
    do: {extract_link_id(session), "expired"}

  defp map_status("invoice.paid", _data), do: :ignored
  defp map_status("invoice.payment_failed", _data), do: :ignored
  defp map_status("payment_intent.succeeded", _data), do: :ignored
  defp map_status("payment_intent.payment_failed", _data), do: :ignored

  defp map_status(_type, _data), do: :ignored

  defp extract_link_id(%{payment_link: link_id}) when is_binary(link_id), do: link_id
  defp extract_link_id(%{"payment_link" => link_id}) when is_binary(link_id), do: link_id
  defp extract_link_id(_), do: nil

  defp update_link_status(link_id, status) do
    case PaymentLinkStore.get(link_id) do
      nil ->
        :ok

      _link ->
        PaymentLinkStore.update_status(link_id, status)
        Phoenix.PubSub.broadcast(@pubsub, @topic, {:payment_link_status_updated, link_id, status})
        {:ok, %{link_id: link_id, status: status}}
    end
  end
end
