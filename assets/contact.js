/* One shared contact address. Keep the two parts separate in source files. */
(() => {
  'use strict';
  const user = 'funatahiroki';
  const domain = 'gmail.com';
  const render = () => {
    document.querySelectorAll('[data-contact-email]').forEach(container => {
      const address = [user, domain].join('@');
      const link = document.createElement('a');
      link.className = 'email-link';
      link.href = 'mailto:' + address;
      link.textContent = address;
      container.replaceChildren(link);
    });
  };
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', render);
  else render();
})();
