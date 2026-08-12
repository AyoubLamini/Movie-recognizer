# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Users

Casual movie watchers trying to remember a movie they forgot the title of.

## Product Purpose

A movie recognition application that helps users effortlessly identify movies and TV series using AI analysis from three input modes: text description, an image, or a short video clip.

## Positioning

Unlike traditional search engines, it accepts vague memories, scenes, or clips to identify media. The experience mirrors a premium SaaS product rather than a typical streaming service, focusing entirely on fast, confident identification and clean presentation.

## Operating Context

Mobile usage on iOS and Android. Users are likely searching on the go, during conversations, or while browsing other media, requiring an interface that makes switching between text, image, and video inputs obvious and effortless.

## Capabilities and Constraints

- Core input modes: Text description, Image upload, Video clip upload.
- Required integrations: OpenRouter/DeepSeek for AI-powered suggestions, OMDB API for rich movie details (posters, ratings, cast, plot).
- Results presentation: Clean cards featuring poster, title, year, genres, short description, match/confidence indicator, and a clear "View Details" action.

## Brand Commitments

- **Aesthetic**: Minimal, modern, clean, and lightweight SaaS-style interface. 80-90% neutral/white with 10-20% blue. No excessive gradients or glassmorphism.
- **Color Palette**: Background `#F8FAFC`, Surface `#FFFFFF`, Primary `#2563EB`, Hover `#1D4ED8`, Light Blue `#EFF6FF`, Accent `#60A5FA`, Main Text `#0F172A`, Secondary Text `#64748B`, Borders `#E2E8F0`, Success `#16A34A`, Error `#DC2626`.
- **Typography**: Inter or similar modern sans-serif.
- **Design Details**: Lots of whitespace, 12-16px rounded corners, subtle borders, very soft shadows, smooth 150-250ms transitions. Blue reserved for primary actions, active states, and important highlights.
- **Layout**: Prominent hero section stating "Find any movie. Describe it, show us a scene, or upload a short clip."

## Evidence on Hand

- Existing Flutter single-file implementation (`lib/main.dart`) integrating with OMDB and OpenRouter APIs.

## Product Principles

1. **Effortless Input**: Getting the user's memory into the system (via text, image, or video) must be frictionless.
2. **Clarity over Decoration**: Prioritize usability, accessibility, and visual hierarchy over decorative cinematic effects.
3. **Confident Answers**: Present results with clear match/confidence indicators so users know they've found the right film.
