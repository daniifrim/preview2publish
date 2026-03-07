# Splash! The Salon - Design System

## Product Context

**Business:** Splash! The Salon - Award-winning hair salon in Chattanooga, TN (Est. 2003)  
**Services:** Haircuts, color, highlights, extensions, special occasion styling  
**Target Audience:** Local residents seeking premium hair services  
**Brand Values:** Excellence, warmth, professionalism, family-oriented

## Visual Direction

**Style:** Luxury-focused, editorial design with elegant typography and sophisticated color palette. Warm, inviting, and premium feel that reflects the salon's award-winning reputation.

### Color Palette

```
Primary Background: #fdf8f3 (warm off-white)
Secondary Background: #f5f0eb (warm cream)
Accent Color: #e4a4bd (dusty rose - perfect for beauty/salon)
Primary Text: #262626 (charcoal)
Secondary Text: #262626/70 (charcoal with 70% opacity)
```

### Typography

**Primary Font:** League Spartan (geometric sans-serif)

- Headings: font-weight 700-900, tracking-tighter, line-height 0.8
- Body: font-weight 400-500
- Utility Labels: font-size 10px, font-weight 900, tracking 0.4em (uppercase)

### Animation & Interaction

- **Transitions:** cubic-bezier(0.16, 1, 0.3, 1) with 1s duration
- **Image Effects:** Grayscale(100%) by default, grayscale(0%) on hover with scale(1.08)
- **Navigation:** Glassmorphism effect with backdrop-filter: blur(12px) and subtle 1px border at 5% opacity
- **Scroll Animations:** Reveal-up animations for content blocks (opacity: 0 → 1, translateY: 40px → 0)

## Layout Structure

### Navigation
- Fixed top, 80px height
- Logo left: "SPLASH!" in bold uppercase
- Center: Menu items in 10px uppercase tracking-widest
- Right: Pill-shaped CTA button (#e4a4bd background, #262626 text)
- Glassmorphism: background rgba(253, 248, 243, 0.8), blur(12px)

### Hero Section
- Full viewport height
- Left: Massive headline (15vw font-size, line-height 0.8)
  - One word in lowercase italics with #e4a4bd color
- Right: Large card with 24px border-radius, grayscale-to-color image
- Phone number prominently displayed
- Floating badge with accent color

### Services Section
- Background #f5f0eb
- 3-column grid with 1px borders
- Each card: 40px padding
- Hover: background shifts from #fdf8f3 to #e4a4bd
- Icons: 4xl size, transition from #e4a4bd to #262626 on hover

### Reviews/Testimonials
- Clean, elegant quote layout
- 4.9 star rating display
- Verbatim quotes from Yelp/Google reviews
- Reviewer attribution

### Hours & Contact
- Two-column layout
- Hours table with clear typography
- Contact information with icons
- Google Maps embed
- "Now accepting new clients" callout

### Footer
- Background #f5f0eb
- Brand info, navigation, social links
- 12-column grid layout

## Special Components

### Floating Badge
- 160px diameter circle
- Background #e4a4bd, text #262626
- Bounce animation (4s ease-in-out infinite)

### Reveal-Up Wrapper
- Starts: opacity: 0, transform: translateY(40px)
- Active: opacity: 1, transform: translateY(0)
- Intersection observer with 0.15 threshold

## Content Requirements

### Anti-Hallucination Rules
- ✅ Use ONLY verified facts from Instagram, Google Maps, Yelp
- ✅ Verbatim review quotes only
- ✅ Real services offered
- ✅ Actual hours and contact info
- ❌ No invented testimonials
- ❌ No placeholder text
- ❌ No fabricated awards or claims

### Required Sections
1. Hero with phone CTA
2. About (establishment year, awards)
3. Services grid
4. Reviews (verbatim quotes)
5. Hours & Contact
6. Google Maps

### Brand Elements
- Instagram photos (grayscale-to-color effect)
- Award badges: "Voted Best of the Best", "Featured in Country Music Weekly"
- "Est. 2003" tagline
- Phone: (423) 892-9929
- Address: 8643 E Brainerd Rd, Chattanooga, TN 37421

## Technical Notes

- Mobile-first responsive design
- Smooth scroll behavior
- Accessible color contrast
- Fast loading (no heavy scripts)
- SEO-friendly structure