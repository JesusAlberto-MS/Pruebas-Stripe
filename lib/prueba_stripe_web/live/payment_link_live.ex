defmodule PruebaStripeWeb.PaymentLinkLive do
  use PruebaStripeWeb, :live_view

  alias PruebaStripeWeb.PaymentLinkStore
  alias Stripe.PaymentLink

  @price_one_time "price_1TtWUQCeKRHB4nEhmt4Vh9CD"
  @price_subscription "price_1TtWSuCeKRHB4nEhtlxowVdf"
  @price_bundle "price_1TtWYGCeKRHB4nEhSkqJlUjB"

  @pubsub PruebaStripe.PubSub
  @topic "payment_links"

  @impl true
  def mount(_params, _session, socket) do
    Phoenix.PubSub.subscribe(@pubsub, @topic)

    {:ok,
     socket
     |> assign(:page_title, "Stripe Payment Links")
     |> assign(:loading?, false)
     |> assign(:payment_links, PaymentLinkStore.all())}
  end

  @impl true
  def handle_event("create", %{"type" => type}, socket) do
    socket = assign(socket, :loading?, true)
    params = build_params(type)

    case PaymentLink.create(params) do
      {:ok, link} ->
        formatted = format_link(link, type)
        PaymentLinkStore.put(formatted)

        {:noreply,
         socket
         |> assign(:loading?, false)
         |> assign(:payment_links, PaymentLinkStore.all())
         |> put_flash(:info, "Payment link creado correctamente")}

      {:error, %Stripe.Error{message: message} = err} ->
        {:noreply,
         socket
         |> assign(:loading?, false)
         |> put_flash(:error, "Error de Stripe (#{err.code || "unknown"}): #{message}")}
    end
  end

  @impl true
  def handle_info({:payment_link_status_updated, link_id, status}, socket) do
    {:noreply,
     socket
     |> assign(:payment_links, PaymentLinkStore.all())
     |> put_flash(:info, "Link #{link_id} → #{humanize_status(status)}")}
  end

  defp build_params("one_time") do
    %{
      line_items: [%{price: @price_one_time, quantity: 1}]
    }
  end

  defp build_params("subscription_trial") do
    %{
      line_items: [%{price: @price_subscription, quantity: 1}],
      subscription_data: %{trial_period_days: 7}
    }
  end

  defp build_params("bundle") do
    %{
      line_items: [
        %{price: @price_one_time, quantity: 2},
        %{price: @price_bundle, quantity: 1}
      ],
      metadata: %{
        campaign: "summer_2026",
        source: "liveview_demo"
      }
    }
  end

  defp build_params("promo_codes") do
    %{
      line_items: [%{price: @price_one_time, quantity: 1}],
      allow_promotion_codes: true
    }
  end

  defp build_params("adjustable_qty") do
    %{
      line_items: [
        %{
          price: @price_one_time,
          quantity: 1,
          adjustable_quantity: %{enabled: true, minimum: 1, maximum: 10}
        }
      ]
    }
  end

  defp format_link(link, type) do
    %{
      id: link.id,
      url: link.url,
      type: type,
      status: "pending",
      created_at: DateTime.utc_now()
    }
  end

  defp humanize_type("one_time"), do: "Pago único"
  defp humanize_type("subscription_trial"), do: "Suscripción + trial"
  defp humanize_type("bundle"), do: "Bundle"
  defp humanize_type("promo_codes"), do: "Códigos promo"
  defp humanize_type("adjustable_qty"), do: "Cantidad ajustable"
  defp humanize_type(other), do: other

  defp type_badge_class("one_time"), do: "badge-primary"
  defp type_badge_class("subscription_trial"), do: "badge-secondary"
  defp type_badge_class("bundle"), do: "badge-accent"
  defp type_badge_class("promo_codes"), do: "badge-info"
  defp type_badge_class("adjustable_qty"), do: "badge-warning"
  defp type_badge_class(_), do: "badge-neutral"

  defp humanize_status("paid"), do: "pagado"
  defp humanize_status("pending"), do: "pendiente"
  defp humanize_status("failed"), do: "fallido"
  defp humanize_status("expired"), do: "expirado"
  defp humanize_status(other), do: other

  defp status_badge_class("paid"), do: "badge-success"
  defp status_badge_class("pending"), do: "badge-warning"
  defp status_badge_class("failed"), do: "badge-error"
  defp status_badge_class("expired"), do: "badge-neutral"
  defp status_badge_class(_), do: "badge-ghost"

  defp status_icon("paid"), do: "hero-check-circle"
  defp status_icon("pending"), do: "hero-clock"
  defp status_icon("failed"), do: "hero-x-circle"
  defp status_icon("expired"), do: "hero-no-symbol"
  defp status_icon(_), do: "hero-question-mark-circle"
end
