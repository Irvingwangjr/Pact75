/* ==========================================================================
   Pact75 Official Marketing Site — Language, Interactions & GSAP Motion
   Static ES2020+, deferred before assets/wax.js and ritual.js.
   ========================================================================== */

(() => {
  "use strict";

  /* Repair only the initial invite landing, never history restoration or user scrolling. */
  const settleInitialRitualLink = () => {
    const initialURL = window.location.href;
    const navigation = performance.getEntriesByType("navigation")[0];
    if (window.location.hash !== "#ritual" || navigation?.type === "back_forward") return;

    const pending = new AbortController();
    const cancel = () => pending.abort();
    const options = { capture: true, passive: true, signal: pending.signal };
    // Input intent, not scroll events: the browser's own hash scroll must not cancel us.
    ["pointerdown", "touchstart", "wheel", "keydown", "click", "hashchange", "popstate", "pagehide"]
      .forEach((type) => window.addEventListener(type, cancel, options));
    const stillPending = () => !pending.signal.aborted && window.location.href === initialURL;
    const layoutFrame = () => new Promise((resolve) => requestAnimationFrame(resolve));

    const land = async () => {
      try {
        if (document.fonts) await document.fonts.ready;
        // Let every load handler and the browser's initial fragment navigation run first.
        await layoutFrame();
        await layoutFrame();
        if (!stillPending()) return;
        if (window.gsap && window.ScrollTrigger) window.ScrollTrigger.refresh();
        // ScrollTrigger may restore its recorded scroll position on the next frame.
        await layoutFrame();
        await layoutFrame();
        if (!stillPending()) return;

        const ritual = document.getElementById("ritual");
        if (!ritual) return;
        const header = document.querySelector(".site-header");
        const margin = parseFloat(getComputedStyle(ritual).scrollMarginTop) || 0;
        const padding = parseFloat(getComputedStyle(document.documentElement).scrollPaddingTop) || 0;
        const inset = Math.max(margin + padding, header?.getBoundingClientRect().bottom || 0);
        const scroller = document.scrollingElement || document.documentElement;
        const top = Math.max(0, Math.min(
          window.scrollY + ritual.getBoundingClientRect().top - inset,
          scroller.scrollHeight - scroller.clientHeight
        ));
        if (Math.abs(window.scrollY - top) > 2) {
          // Explicit instant overrides CSS smooth scrolling and interrupts a stalled hash scroll.
          window.scrollTo({ top, left: window.scrollX, behavior: "instant" });
        }
      } finally {
        cancel(); // No input, navigation, or scroll listeners survive this one-shot correction.
      }
    };

    if (document.readyState === "complete") land();
    else window.addEventListener("load", land, { once: true, signal: pending.signal });
  };
  settleInitialRitualLink();

  /* ------------------------------------------------------------------------
     1. Language State & Synchronous Init (runs BEFORE ritual.js)
     ------------------------------------------------------------------------ */
  const detectInitialLang = () => {
    const primary =
      (Array.isArray(navigator.languages) && navigator.languages[0]) ||
      navigator.language ||
      "en";
    return /^zh\b/i.test(String(primary)) ? "zh-CN" : "en";
  };

  let currentLang = detectInitialLang();
  document.documentElement.lang = currentLang;

  const isInRitual = (el) => Boolean(el && el.closest && el.closest("#ritual"));

  const metaCopy = {
    en: {
      title: "Pact75 — A pinky promise to yourself.",
      description:
        "Pick a few daily habits on iPhone. Collect a wax seal for every day you keep them."
    },
    "zh-CN": {
      title: "Pact75 — 和自己拉个钩。",
      description:
        "在 iPhone 上定几件每日小事。每做到一天，就为今天盖一枚火漆印。"
    }
  };

  /* Data for interactive hero phone preview & #journal editorial spreads */
  const HERO_SCREENS = [
    {
      src: "assets/today.webp",
      en: "Today",
      zh: "今日",
      altEn: "Pact75 iPhone app preview showing Today habit checklist",
      altZh: "Pact75 iPhone 今日习惯清单预览"
    },
    {
      src: "assets/journey.webp",
      en: "Seal wall",
      zh: "印章墙",
      altEn: "Pact75 iPhone app preview showing dated wax seal calendar wall",
      altZh: "Pact75 iPhone 每日火漆印章墙预览"
    },
    {
      src: "assets/album.webp",
      en: "Photos",
      zh: "日常相册",
      altEn: "Pact75 iPhone app preview showing private dated photo album",
      altZh: "Pact75 iPhone 本机日期相册预览"
    },
    {
      src: "assets/share.webp",
      en: "Share card",
      zh: "纪念卡",
      altEn: "Pact75 iPhone app preview showing Sweet Promise 4:5 share card",
      altZh: "Pact75 iPhone 4:5 甜约纪念分享卡预览"
    },
    {
      src: "assets/closing.webp",
      en: "Closing",
      zh: "封底归档",
      altEn: "Pact75 iPhone app preview showing finished pact closing page",
      altZh: "Pact75 iPhone 约定完成封底归档页预览"
    }
  ];

  const JOURNAL_SPREADS = [
    {
      tabId: "tab-today",
      phone: "assets/today.webp",
      art: "assets/cafe.webp",
      isPolaroid: false,
      sticker: "assets/water.webp",
      stickerAlt: "assets/walk.webp",
      altPhoneEn: "Pact75 Today screen preview",
      altPhoneZh: "Pact75 今日页面预览",
      altArtEn: "Morning cafe watercolor cover art",
      altArtZh: "晨间咖啡水彩封面插画",
      noteEn: "the bookmark finally moved!",
      noteZh: "书签终于往后挪了！",
      titleEn: "A little list for today.",
      titleZh: "今天，就这几件小事。",
      bodyEn:
        "A glass of water, ten pages, a walk around the block. Mark each one as you go. Finish today's list and fill that dotted circle with a wax seal.",
      bodyZh:
        "喝了水，读了十页，出门走了一圈。做一件，记一件。今天的小事都完成了，就在虚线圈里盖上火漆印。",
      fact1En: "3–7 habits, picked by you",
      fact1Zh: "自己挑 3–7 件小事",
      fact2En: "Saved on your iPhone",
      fact2Zh: "存在你的 iPhone 里"
    },
    {
      tabId: "tab-journey",
      phone: "assets/journey.webp",
      art: "assets/coast.webp",
      isPolaroid: false,
      sticker: "assets/walk.webp",
      stickerAlt: null,
      altPhoneEn: "Pact75 Seal Wall calendar preview",
      altPhoneZh: "Pact75 印章墙日历预览",
      altArtEn: "Mediterranean coast watercolor cover illustration",
      altArtZh: "夏日海岸水彩封面插画",
      noteEn: "another day, another seal",
      noteZh: "今天又多了一枚",
      titleEn: "Look at all those days you kept going.",
      titleZh: "原来已经做到了这么多天。",
      bodyEn:
        "Each day you finish your list, a rose wax seal joins your calendar. Tap a date to look back at what you did. Need a rest? Pause for a day and your finish date moves back a day too.",
      bodyZh:
        "每天做完清单，日历上就多一枚玫红色的火漆印。点开日期，看看那天做了什么。需要休息就暂停一天，结束日期也跟着往后挪一天。",
      fact1En: "30, 60, 75, or 90 days",
      fact1Zh: "30、60、75 或 90 天，由你选",
      fact2En: "One seal per completed day",
      fact2Zh: "每完成一天，盖一枚印章"
    },
    {
      tabId: "tab-album",
      phone: "assets/album.webp",
      art: "assets/book.webp",
      isPolaroid: false,
      sticker: "assets/read.webp",
      stickerAlt: null,
      altPhoneEn: "Pact75 Photo Album mosaic preview",
      altPhoneZh: "Pact75 日期相册预览",
      altArtEn: "Open book watercolor cover illustration",
      altArtZh: "翻开的书本水彩封面插画",
      noteEn: "that sky on the way home",
      noteZh: "回家路上的那片晚霞",
      titleEn: "A few things you'll want to remember.",
      titleZh: "有些小事，想留着以后看。",
      bodyEn:
        "The sky on your evening walk, a page worth keeping. Add a photo and a few words to your day, then browse the album to see what you were up to.",
      bodyZh:
        "散步时的晚霞，书里舍不得翻过的一页。给今天留张照片，再写上几句话。以后翻翻相册，就想起那天在做什么。",
      fact1En: "Photos arranged by date",
      fact1Zh: "照片按日期收好",
      fact2En: "Room for a daily note",
      fact2Zh: "每天都能写几句"
    },
    {
      tabId: "tab-share",
      phone: "assets/share.webp",
      art: "assets/sweet.webp",
      isPolaroid: true,
      sticker: null,
      stickerAlt: null,
      altPhoneEn: "Pact75 Sweet Promise share card preview",
      altPhoneZh: "Pact75 甜约纪念分享卡预览",
      altArtEn: "Sweet Promise 4:5 polaroid paper with red wax heart",
      altArtZh: "甜约 4:5 爱心火漆拍立得画纸",
      noteEn: "sending this to a friend",
      noteZh: "这张想发给朋友看",
      titleEn: "A little card for how far you've come.",
      titleZh: "把做到的这些天，做成一张纪念卡。",
      bodyEn:
        "Earn your first seal, then make a card with your progress. Choose Sweet, Postcard, or Sea blue. Save it for yourself or send it to a friend who's been cheering you on.",
      bodyZh:
        "盖下第一枚印章，就能把进度做成纪念卡。甜约、明信片、海蓝，挑一款喜欢的。存下来留个纪念，也可以发给一直给你加油的朋友。",
      fact1En: "Three card styles",
      fact1Zh: "三款纪念卡样式",
      fact2En: "Save a 4:5 image",
      fact2Zh: "保存为 4:5 图片"
    },
    {
      tabId: "tab-closing",
      phone: "assets/closing.webp",
      art: "assets/trail.webp",
      isPolaroid: false,
      sticker: "assets/walk.webp",
      stickerAlt: "assets/read.webp",
      altPhoneEn: "Pact75 Closing and archive screen preview",
      altPhoneZh: "Pact75 封底与归档页面预览",
      altArtEn: "Sunlit mountain trail watercolor cover illustration",
      altArtZh: "晴朗山径水彩封面插画",
      noteEn: "look how much has happened",
      noteZh: "不知不觉，攒了这么多页",
      titleEn: "The last page is worth keeping too.",
      titleZh: "最后一页，也好好收着。",
      bodyEn:
        "On the final day, open the letter you left for yourself. Finish your pact and keep the journal to look back through. When you're ready for another, choose a new cover and begin again.",
      bodyZh:
        "到了最后一天，拆开当初留给自己的信。约定完成了，这本手帐也收好了，想看时就翻翻。等想开始下一段，再挑个新封面，从第 1 天写起。",
      fact1En: "Your letter opens on the final day",
      fact1Zh: "最后一天拆开给自己的信",
      fact2En: "Past journals stay readable",
      fact2Zh: "以前的手帐还能翻看"
    }
  ];

  let activeHeroIndex = 0;
  let activeSpreadIndex = 0;
  let letterOpen = false;

  const langBtn = document.getElementById("language");

  /* Cache original English copy for all site-owned [data-zh] elements */
  const cacheEnglishStrings = () => {
    document.querySelectorAll("[data-zh]").forEach((el) => {
      if (isInRitual(el)) return;
      if (el.dataset.en === undefined) {
        el.dataset.en = el.textContent;
      }
    });
    document.querySelectorAll("[data-zh-aria]").forEach((el) => {
      if (isInRitual(el)) return;
      if (el.dataset.enAria === undefined) {
        el.dataset.enAria = el.getAttribute("aria-label") || "";
      }
    });
  };

  const updateHeroPhoneLabel = () => {
    const labelEl = document.getElementById("hero-phone-label");
    const imgEl = document.getElementById("hero-phone-img");
    const screen = HERO_SCREENS[activeHeroIndex];
    if (!screen) return;
    const annotationEl = document.querySelector(".scrap-annotation");
    if (annotationEl) annotationEl.hidden = activeHeroIndex !== 0;
    const idx = activeHeroIndex + 1;
    const total = HERO_SCREENS.length;
    if (labelEl) {
      labelEl.textContent =
        currentLang === "zh-CN"
          ? `点手机翻看预览 · ${idx}/${total} ${screen.zh}`
          : `Tap phone · ${idx}/${total} ${screen.en}`;
    }
    if (imgEl) {
      imgEl.alt = currentLang === "zh-CN" ? screen.altZh : screen.altEn;
    }
  };

  const updateLetterLabel = () => {
    const el = document.getElementById("letter-seal-label");
    if (!el) return;
    if (currentLang === "zh-CN") {
      el.textContent = letterOpen ? "折起来" : "拆开看看";
    } else {
      el.textContent = letterOpen ? "Fold back" : "Unfold";
    }
  };

  const applySpreadCopy = (spread) => {
    const zh = currentLang === "zh-CN";
    const marginEl = document.getElementById("spread-margin-note");
    const titleEl = document.getElementById("spread-title");
    const bodyEl = document.getElementById("spread-body");
    const fact1El = document.getElementById("spread-fact");
    const fact2El = document.getElementById("spread-fact-2");
    const phoneImg = document.getElementById("spread-phone-img");
    const artImg = document.getElementById("spread-art-img");

    if (marginEl) marginEl.textContent = zh ? spread.noteZh : spread.noteEn;
    if (titleEl) titleEl.textContent = zh ? spread.titleZh : spread.titleEn;
    if (bodyEl) bodyEl.textContent = zh ? spread.bodyZh : spread.bodyEn;
    if (fact1El) fact1El.textContent = zh ? spread.fact1Zh : spread.fact1En;
    if (fact2El) fact2El.textContent = zh ? spread.fact2Zh : spread.fact2En;
    if (phoneImg) phoneImg.alt = zh ? spread.altPhoneZh : spread.altPhoneEn;
    if (artImg) artImg.alt = zh ? spread.altArtZh : spread.altArtEn;
  };

  const applyLanguage = (lang, { dispatch = false } = {}) => {
    currentLang = lang === "zh-CN" ? "zh-CN" : "en";
    document.documentElement.lang = currentLang;

    const zh = currentLang === "zh-CN";
    const meta = metaCopy[currentLang];
    if (meta) {
      document.title = meta.title;
      const desc = document.querySelector('meta[name="description"]');
      if (desc) desc.setAttribute("content", meta.description);
    }

    document.querySelectorAll("[data-zh]").forEach((el) => {
      if (isInRitual(el)) return;
      if (el.dataset.en === undefined) el.dataset.en = el.textContent;
      el.textContent = zh ? el.dataset.zh : el.dataset.en;
    });

    document.querySelectorAll("[data-zh-aria]").forEach((el) => {
      if (isInRitual(el)) return;
      if (el.dataset.enAria === undefined) {
        el.dataset.enAria = el.getAttribute("aria-label") || "";
      }
      el.setAttribute("aria-label", zh ? el.dataset.zhAria : el.dataset.enAria);
    });

    if (langBtn) {
      langBtn.textContent = zh ? "EN" : "中文";
      langBtn.setAttribute(
        "aria-label",
        zh ? "Switch site language to English" : "切换页面语言为简体中文"
      );
    }

    updateHeroPhoneLabel();
    updateLetterLabel();
    applySpreadCopy(JOURNAL_SPREADS[activeSpreadIndex]);

    if (dispatch) {
      window.dispatchEvent(
        new CustomEvent("pactlang", { detail: { lang: currentLang } })
      );
    }
  };

  /* Synchronous init before ritual.js runs */
  cacheEnglishStrings();
  applyLanguage(currentLang, { dispatch: false });

  if (langBtn) {
    langBtn.addEventListener("click", () => {
      const next = currentLang === "zh-CN" ? "en" : "zh-CN";
      applyLanguage(next, { dispatch: true });
    });
  }

  /* ------------------------------------------------------------------------
     2. Interactive Features & Motion (wired on DOMContentLoaded, after wax.js)
     ------------------------------------------------------------------------ */
  const prefersReducedMotion = () =>
    window.matchMedia &&
    window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  const initSite = () => {
    const gsap = window.gsap || null;
    const ScrollTrigger = window.ScrollTrigger || null;
    const reduced = prefersReducedMotion();

    if (gsap && ScrollTrigger) {
      gsap.registerPlugin(ScrollTrigger);
    }

    const ambientTweens = [];
    let heroMotionReady = !gsap || reduced;

    /* ---- Sticky header scroll border ---- */
    const header = document.querySelector(".site-header");
    const syncHeader = () => {
      if (!header) return;
      header.classList.toggle("is-scrolled", window.scrollY > 24);
    };
    syncHeader();
    window.addEventListener("scroll", syncHeader, { passive: true });

    /* ---- Optional WebGL Wax Seal (assets/wax.js -> window.PactWax) ---- */
    const sealBtn = document.getElementById("hero-seal");
    const sealCanvas = document.getElementById("hero-seal-canvas");
    let waxPour = null;
    let waxFailed = false;
    const useSealFallback = () => {
      waxFailed = true;
      waxPour = null;
      if (sealBtn) sealBtn.classList.remove("is-webgl");
    };
    const stampSeal = () => {
      if (!waxPour || waxFailed) return;
      try {
        // PactWax returns a callable; pouring returns true on success, false on failure.
        if (waxPour("75") !== true || waxFailed) {
          useSealFallback();
          return;
        }
        sealBtn.classList.add("is-webgl");
      } catch (_) {
        useSealFallback();
      }
    };

    if (sealBtn && sealCanvas) {
      sealBtn.classList.remove("is-webgl");
      sealCanvas.addEventListener("webglcontextlost", useSealFallback, { once: true });
      sealCanvas.addEventListener("webglcontextcreationerror", useSealFallback, { once: true });
      if (typeof window.PactWax === "function") {
        try {
          const api = window.PactWax(sealCanvas, sealBtn);
          if (typeof api === "function" && !waxFailed) {
            waxPour = api;
            stampSeal();
          } else {
            useSealFallback();
          }
        } catch (_) {
          useSealFallback();
        }
      }
    }

    /* ---- Tactile Sticker & Seal Springs ---- */
    document.querySelectorAll("[data-spring]").forEach((el) => {
      el.addEventListener("click", () => {
        if (el === sealBtn) stampSeal();
        // Let the entrance finish before a spring takes ownership of scale.
        if (gsap && !reduced && heroMotionReady) {
          gsap.killTweensOf(el, "scale");
          gsap.fromTo(
            el,
            { scale: 0.89 },
            {
              scale: 1,
              duration: 0.56,
              ease: "elastic.out(1.15, 0.44)"
            }
          );
        }
      });
    });

    /* ---- Interactive Hero iPhone Screenshot Cycler ---- */
    const heroPhoneBtn = document.getElementById("hero-phone");
    const heroPhoneImg = document.getElementById("hero-phone-img");
    let preloadedHero = false;

    const preloadHeroScreens = () => {
      if (preloadedHero) return;
      preloadedHero = true;
      HERO_SCREENS.slice(1).forEach((item) => {
        const img = new Image();
        img.src = item.src;
      });
    };

    if (heroPhoneBtn && heroPhoneImg) {
      heroPhoneBtn.addEventListener("pointerenter", preloadHeroScreens, {
        once: true
      });
      heroPhoneBtn.addEventListener("focus", preloadHeroScreens, {
        once: true
      });

      heroPhoneBtn.addEventListener("click", () => {
        preloadHeroScreens();
        activeHeroIndex = (activeHeroIndex + 1) % HERO_SCREENS.length;
        const next = HERO_SCREENS[activeHeroIndex];

        if (gsap && !reduced) {
          gsap.killTweensOf(heroPhoneImg);
          gsap.to(heroPhoneImg, {
            opacity: 0.15,
            y: -10,
            scale: 0.985,
            duration: 0.14,
            ease: "power2.in",
            onComplete: () => {
              heroPhoneImg.src = next.src;
              updateHeroPhoneLabel();
              gsap.fromTo(
                heroPhoneImg,
                { opacity: 0.15, y: 12, scale: 0.985 },
                {
                  opacity: 1,
                  y: 0,
                  scale: 1,
                  duration: 0.34,
                  ease: "power3.out"
                }
              );
            }
          });
          const shell = heroPhoneBtn.querySelector(".iphone-shell");
          if (shell) {
            gsap.killTweensOf(shell, "scale");
            gsap.fromTo(
              shell,
              { scale: 0.975 },
              {
                scale: 1,
                duration: 0.45,
                ease: "elastic.out(1, 0.55)",
                clearProps: "transform"
              }
            );
          }
        } else {
          heroPhoneImg.src = next.src;
          updateHeroPhoneLabel();
        }
      });
    }

    /* ---- Interactive #journal 5-Spread Animated Gallery ---- */
    const tabs = Array.from(document.querySelectorAll(".journal-tab"));
    const prevBtn = document.getElementById("journal-prev");
    const nextBtn = document.getElementById("journal-next");
    const counterEl = document.getElementById("journal-counter");
    const spreadPanel = document.getElementById("journal-spread");
    const spreadPhoneImg = document.getElementById("spread-phone-img");
    const spreadArtWrap = document.getElementById("spread-art");
    const spreadArtImg = document.getElementById("spread-art-img");
    const spreadSticker = document.getElementById("spread-sticker");
    const spreadStickerAlt = document.getElementById("spread-sticker-alt");
    const spreadEditorial = document.getElementById("spread-editorial");

    const swapSpreadDOM = (index) => {
      const spread = JOURNAL_SPREADS[index];
      if (!spread) return;
      activeSpreadIndex = index;

      tabs.forEach((tab, idx) => {
        const active = idx === index;
        tab.classList.toggle("is-active", active);
        tab.setAttribute("aria-selected", active ? "true" : "false");
        tab.tabIndex = active ? 0 : -1;
      });

      if (spreadPanel) {
        spreadPanel.setAttribute("aria-labelledby", spread.tabId);
      }
      if (counterEl) {
        counterEl.textContent = `${index + 1} / ${JOURNAL_SPREADS.length}`;
      }
      if (spreadPhoneImg) {
        spreadPhoneImg.src = spread.phone;
      }
      if (spreadArtImg && spreadArtWrap) {
        spreadArtImg.src = spread.art;
        spreadArtWrap.classList.toggle("is-polaroid", Boolean(spread.isPolaroid));
      }
      if (spreadSticker) {
        if (spread.sticker) {
          spreadSticker.src = spread.sticker;
          spreadSticker.classList.remove("is-hidden");
        } else {
          spreadSticker.classList.add("is-hidden");
        }
      }
      if (spreadStickerAlt) {
        if (spread.stickerAlt) {
          spreadStickerAlt.src = spread.stickerAlt;
          spreadStickerAlt.classList.remove("is-hidden");
        } else {
          spreadStickerAlt.classList.add("is-hidden");
        }
      }

      applySpreadCopy(spread);
    };

    let spreadTimeline = null;
    let requestedSpreadIndex = activeSpreadIndex;

    const goToSpread = (targetIndex, direction = 1) => {
      const len = JOURNAL_SPREADS.length;
      const nextIndex = ((targetIndex % len) + len) % len;
      if (nextIndex === requestedSpreadIndex) return;
      requestedSpreadIndex = nextIndex;

      // Rapid navigation replaces the previous turn, including its pending DOM swap.
      if (spreadTimeline) {
        spreadTimeline.kill();
        spreadTimeline = null;
      }
      if (gsap && !reduced && spreadPhoneImg && spreadArtWrap && spreadEditorial) {
        const stickers = [spreadSticker, spreadStickerAlt].filter(Boolean);
        gsap.set(stickers, { clearProps: "scale,opacity" });
        const outX = direction >= 0 ? -24 : 24;
        const inX = direction >= 0 ? 28 : -28;
        const rotY = direction >= 0 ? -9 : 9;

        const tl = gsap.timeline({ onComplete: () => { spreadTimeline = null; } });
        spreadTimeline = tl;
        tl.to([spreadPhoneImg.parentElement, spreadArtWrap, spreadEditorial], {
          opacity: 0,
          x: outX,
          rotateY: rotY,
          duration: 0.18,
          ease: "power2.in",
          stagger: 0.02,
          onComplete: () => swapSpreadDOM(nextIndex)
        }).fromTo(
          [spreadArtWrap, spreadPhoneImg.parentElement, spreadEditorial],
          { opacity: 0, x: inX, rotateY: -rotY * 0.7 },
          {
            opacity: 1,
            x: 0,
            rotateY: 0,
            duration: 0.44,
            ease: "power3.out",
            stagger: 0.045,
            immediateRender: false,
            clearProps: "transform,opacity"
          }
        );

        const nextSpread = JOURNAL_SPREADS[nextIndex];
        const visibleStickers = [
          nextSpread.sticker && spreadSticker,
          nextSpread.stickerAlt && spreadStickerAlt
        ].filter(Boolean);
        if (visibleStickers.length) {
          tl.fromTo(
            visibleStickers,
            { scale: 0.78, opacity: 0 },
            {
              scale: 1,
              opacity: 1,
              duration: 0.45,
              ease: "back.out(1.8)",
              immediateRender: false,
              clearProps: "scale,opacity"
            },
            "-=0.28"
          );
        }
      } else {
        swapSpreadDOM(nextIndex);
      }
    };

    tabs.forEach((tab, idx) => {
      tab.tabIndex = idx === activeSpreadIndex ? 0 : -1;
      tab.addEventListener("click", () => {
        const dir = idx >= requestedSpreadIndex ? 1 : -1;
        goToSpread(idx, dir);
      });
      tab.addEventListener("keydown", (event) => {
        if (event.key === "ArrowRight") {
          event.preventDefault();
          const next = (idx + 1) % tabs.length;
          tabs[next].focus();
          goToSpread(next, 1);
        } else if (event.key === "ArrowLeft") {
          event.preventDefault();
          const prev = (idx - 1 + tabs.length) % tabs.length;
          tabs[prev].focus();
          goToSpread(prev, -1);
        }
      });
    });

    if (prevBtn) {
      prevBtn.addEventListener("click", () => goToSpread(requestedSpreadIndex - 1, -1));
    }
    if (nextBtn) {
      nextBtn.addEventListener("click", () => goToSpread(requestedSpreadIndex + 1, 1));
    }

    /* ---- Interactive Unfolding Day 75 Letter ---- */
    const letterCard = document.getElementById("folded-letter");
    const letterBtn = document.getElementById("letter-toggle");
    const letterPanel = document.getElementById("letter-body-panel");

    if (letterCard && letterBtn && letterPanel) {
      letterBtn.addEventListener("click", () => {
        letterOpen = !letterOpen;
        letterCard.setAttribute("data-open", letterOpen ? "true" : "false");
        letterBtn.setAttribute("aria-expanded", letterOpen ? "true" : "false");
        updateLetterLabel();

        if (letterOpen) {
          letterPanel.hidden = false;
          if (gsap && !reduced) {
            gsap.killTweensOf(letterPanel);
            gsap.fromTo(
              letterPanel,
              { height: 0, opacity: 0.35, rotateX: -22 },
              {
                height: "auto",
                opacity: 1,
                rotateX: 0,
                duration: 0.58,
                ease: "power3.out",
                clearProps: "height,transform,opacity"
              }
            );
          }
        } else {
          if (gsap && !reduced) {
            gsap.killTweensOf(letterPanel);
            gsap.to(letterPanel, {
              height: 0,
              opacity: 0,
              rotateX: -14,
              duration: 0.34,
              ease: "power2.inOut",
              onComplete: () => {
                letterPanel.hidden = true;
                gsap.set(letterPanel, { clearProps: "height,transform,opacity" });
              }
            });
          } else {
            letterPanel.hidden = true;
          }
        }
      });
    }

    /* ---- Accessible FAQ Accordion ---- */
    const faqTriggers = Array.from(document.querySelectorAll(".faq-trigger"));

    faqTriggers.forEach((btn) => {
      const panelId = btn.getAttribute("aria-controls");
      const panel = panelId ? document.getElementById(panelId) : null;
      if (!panel) return;

      btn.addEventListener("click", () => {
        const isOpen = btn.getAttribute("aria-expanded") === "true";
        const nextOpen = !isOpen;
        btn.setAttribute("aria-expanded", nextOpen ? "true" : "false");

        if (nextOpen) {
          panel.hidden = false;
          if (gsap && !reduced) {
            gsap.killTweensOf(panel);
            gsap.fromTo(
              panel,
              { height: 0, opacity: 0 },
              {
                height: "auto",
                opacity: 1,
                duration: 0.34,
                ease: "power2.out",
                clearProps: "height,opacity"
              }
            );
          }
        } else {
          if (gsap && !reduced) {
            gsap.killTweensOf(panel);
            gsap.to(panel, {
              height: 0,
              opacity: 0,
              duration: 0.24,
              ease: "power2.in",
              onComplete: () => {
                panel.hidden = true;
                gsap.set(panel, { clearProps: "height,opacity" });
              }
            });
          } else {
            panel.hidden = true;
          }
        }
      });
    });

    /* ----------------------------------------------------------------------
       3. Flagship GSAP Hero Choreography, Pointer Parallax & Scroll Reveals
       (Never hides content when JS slow or prefers-reduced-motion active)
       ---------------------------------------------------------------------- */
    if (gsap && !reduced) {
      /* On-load paper drop & settle (< 1.0s total) */
      const heroTl = gsap.timeline({ defaults: { ease: "power3.out" } });

      heroTl
        .from(".hero-line", {
          y: 26,
          opacity: 0,
          duration: 0.56,
          stagger: 0.06,
          clearProps: "transform,opacity"
        }, 0.02)
        .from(".hero-subcopy, .hero-actions", {
          y: 16,
          opacity: 0,
          duration: 0.48,
          stagger: 0.055,
          clearProps: "transform,opacity"
        }, 0.16);

      /* Drawn red double swoosh & Day 14 arrow */
      document.querySelectorAll(".swoosh-path, .anno-path, .anno-head").forEach((path) => {
        if (typeof path.getTotalLength !== "function") return;
        const len = path.getTotalLength();
        gsap.set(path, { strokeDasharray: len, strokeDashoffset: len });
      });

      heroTl
        .to(".swoosh-path-1", {
          strokeDashoffset: 0,
          duration: 0.54,
          ease: "power2.inOut"
        }, 0.2)
        .to(".swoosh-path-2", {
          strokeDashoffset: 0,
          duration: 0.44,
          ease: "power2.inOut"
        }, 0.32)
        .from(".hero-heart-mark", {
          scale: 0,
          rotation: -18,
          duration: 0.48,
          ease: "back.out(2.3)",
          clearProps: "transform"
        }, 0.36);

      /* Scrapbook desk assemblage falling & settling at staggered beats */
      heroTl
        .from(".scrap-instax", {
          y: -44,
          x: -22,
          rotation: -16,
          opacity: 0,
          duration: 0.62,
          ease: "power3.out",
          clearProps: "opacity"
        }, 0.08)
        .from(".scrap-postcard", {
          y: 36,
          x: 24,
          rotation: 17,
          opacity: 0,
          duration: 0.62,
          ease: "power3.out",
          clearProps: "opacity"
        }, 0.14)
        .from(".scrap-phone-wrap", {
          y: 38,
          scale: 0.94,
          opacity: 0,
          duration: 0.66,
          ease: "power3.out",
          clearProps: "opacity"
        }, 0.1)
        .from(".scrap-cherries", {
          y: -52,
          rotation: -8,
          opacity: 0,
          duration: 0.72,
          ease: "elastic.out(1, 0.62)",
          clearProps: "opacity"
        }, 0.24)
        .from(".scrap-seal", {
          scale: 1.32,
          y: -18,
          opacity: 0,
          duration: 0.52,
          ease: "back.out(2)",
          clearProps: "opacity"
        }, 0.3)
        .from(".scrap-annotation", {
          y: -10,
          opacity: 0,
          duration: 0.42,
          clearProps: "opacity"
        }, 0.36)
        .to(".anno-path", {
          strokeDashoffset: 0,
          duration: 0.38,
          ease: "power2.out"
        }, 0.4)
        .to(".anno-head", {
          strokeDashoffset: 0,
          duration: 0.22,
          ease: "power2.out"
        }, 0.62)
        .from(".sparkle", {
          scale: 0,
          rotation: -45,
          opacity: 0,
          duration: 0.45,
          stagger: 0.08,
          ease: "back.out(2.2)",
          clearProps: "opacity,transform"
        }, 0.42);

      /* Hand off entrance transforms before ambient motion or pointer parallax. */
      heroTl.eventCallback("onComplete", () => {
        heroMotionReady = true;
        const cherryFloat = gsap.to(".scrap-cherries img", {
          y: 5,
          rotation: 2.8,
          duration: 3.1,
          repeat: -1,
          yoyo: true,
          ease: "sine.inOut",
          transformOrigin: "54% 12%"
        });
        ambientTweens.push(cherryFloat);

        document.querySelectorAll(".sparkle").forEach((star, i) => {
          const twinkle = gsap.to(star, {
            scale: 1.2,
            opacity: 0.55,
            rotation: i % 2 === 0 ? 12 : -12,
            duration: 2.1 + i * 0.55,
            delay: i * 0.4,
            repeat: -1,
            yoyo: true,
            ease: "sine.inOut"
          });
          ambientTweens.push(twinkle);
        });
        syncVisibility();
      });

      /* Desktop fine-pointer subtle parallax across hero scrapbook layers */
      const finePointer =
        window.matchMedia &&
        window.matchMedia("(hover: hover) and (pointer: fine)").matches;
      const assemblage = document.getElementById("hero-assemblage");

      if (finePointer && assemblage) {
        const layers = Array.from(assemblage.querySelectorAll("[data-depth]")).map(
          (el) => ({
            el,
            depth: parseFloat(el.dataset.depth || "0.6"),
            quickX: gsap.quickTo(el, "x", { duration: 0.55, ease: "power3.out" }),
            quickY: gsap.quickTo(el, "y", { duration: 0.55, ease: "power3.out" })
          })
        );

        const heroEl = document.querySelector(".hero");
        if (heroEl && layers.length) {
          heroEl.addEventListener("pointermove", (event) => {
            if (!heroMotionReady) return;
            const rect = heroEl.getBoundingClientRect();
            const nx = (event.clientX - rect.left) / rect.width - 0.5;
            const ny = (event.clientY - rect.top) / rect.height - 0.5;

            layers.forEach((layer) => {
              layer.quickX(nx * 24 * layer.depth);
              layer.quickY(ny * 18 * layer.depth);
            });
          });

          heroEl.addEventListener("pointerleave", () => {
            if (!heroMotionReady) return;
            layers.forEach((layer) => {
              layer.quickX(0);
              layer.quickY(0);
            });
          });
        }
      }

      /* ScrollTrigger subtle parallax & editorial reveals (zero scroll-jacking) */
      if (ScrollTrigger) {
        gsap.to(".scrap-instax", {
          yPercent: -14,
          ease: "none",
          scrollTrigger: {
            trigger: ".hero",
            start: "top top",
            end: "bottom top",
            scrub: true
          }
        });

        gsap.to(".scrap-postcard", {
          yPercent: -10,
          ease: "none",
          scrollTrigger: {
            trigger: ".hero",
            start: "top top",
            end: "bottom top",
            scrub: true
          }
        });

        gsap.to(".scrap-cherries", {
          yPercent: -18,
          ease: "none",
          scrollTrigger: {
            trigger: ".hero",
            start: "top top",
            end: "bottom top",
            scrub: true
          }
        });

        const revealSelectors = [
          ".journal-header",
          ".journal-spread",
          ".letter-intro",
          ".folded-letter",
          ".faq-aside",
          ".faq-list",
          ".closing-inner"
        ];

        revealSelectors.forEach((selector) => {
          const el = document.querySelector(selector);
          if (!el) return;
          gsap.from(el, {
            y: 26,
            opacity: 0,
            duration: 0.65,
            ease: "power3.out",
            clearProps: "transform,opacity",
            scrollTrigger: {
              trigger: el,
              start: "top 86%",
              once: true
            }
          });
        });
      }
    }

    /* ---- Pause ambient animations & marquee on visibility loss ---- */
    const syncVisibility = () => {
      const hidden = Boolean(document.hidden);
      document.body.classList.toggle("is-hidden-tab", hidden);
      ambientTweens.forEach((tw) => {
        if (hidden) tw.pause();
        else tw.resume();
      });
    };
    document.addEventListener("visibilitychange", syncVisibility);
    syncVisibility();
  };

  // Deferred scripts run while interactive; wait for wax.js and ritual.js to finish.
  if (document.readyState !== "complete") {
    document.addEventListener("DOMContentLoaded", initSite, { once: true });
  } else {
    initSite();
  }
})();
