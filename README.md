# Florex — Customer App

Flutter customer app for the Florex flower-shop platform: browse the catalogue, order and track delivery over a Laravel Sanctum API.

**Stack:** Flutter · Dart · Riverpod 3 · go_router · Dio · flutter_secure_storage · image_picker

## Overview

The customer mobile client for the Florex flower shop. Customers browse the catalogue, build a cart, place an order and follow it through to delivery, authenticating against the Laravel backend with Sanctum bearer tokens.

## Features

- Catalogue browsing with categories and product detail
- Cart, checkout and order placement
- Order history and delivery tracking
- Account profile with photo upload, account deletion confirmed by a WhatsApp code
- Links to products, categories, offers and orders open in the app
- Price filter for approved customers, admin-worded intro screens, policy pages, update prompt

## Technical highlights

- Riverpod 3 for state management with go_router navigation
- Dio API client against the Laravel Sanctum REST contract
- Access tokens held in flutter_secure_storage, not plain preferences

## Related repositories

- [`Florex`](https://github.com/riteshlahabar/Florex) — Laravel 13 + Livewire 4 backend, storefront and admin panel

---

Built with **Claude Code (Claude Max)** as the primary development workflow — agent-driven feature delivery, specification and documentation-first development, AI code review and automated test generation.

**Ritesh Lahabar** — Flutter & Laravel developer, Amravati, India  
[GitHub](https://github.com/riteshlahabar) · [LinkedIn](https://www.linkedin.com/in/ritesh-lahabar-0a674b170)
