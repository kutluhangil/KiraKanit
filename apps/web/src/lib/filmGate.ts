/** Marks the page before the first paint when the opening film is about to play. */
export const FILM_CLASS = "is-film";
export const FILM_SEEN = "kirakanit-film";
export const FILM_GATE = `try{if(!matchMedia("(prefers-reduced-motion: reduce)").matches&&!sessionStorage.getItem("${FILM_SEEN}")&&scrollY<9)document.documentElement.classList.add("${FILM_CLASS}")}catch(e){}`;
