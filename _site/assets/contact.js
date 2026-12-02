/* Contact values are supplied by data/contact.json at build time. */
(() => {
  'use strict';
  const render = () => {
    document.querySelectorAll('[data-contact-email]').forEach(container => {
      const user = container.dataset.user;
      const domain = container.dataset.domain;
      if (!user || !domain) return;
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
