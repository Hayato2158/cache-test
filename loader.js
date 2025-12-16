(async () => {
  const res = await fetch('/assets/manifest.json', { cache: 'no-store' });
  const { files } = await res.json();

  for (const file of files) {
    const s = document.createElement('script');
    s.src = `/assets/${file}`;
    document.head.appendChild(s);
  }
})();
