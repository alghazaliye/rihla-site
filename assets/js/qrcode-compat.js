(() => {
  const QRCodeLibrary = window.QRCode;
  if (typeof QRCodeLibrary !== 'function' || typeof QRCodeLibrary.toCanvas === 'function') return;

  QRCodeLibrary.toCanvas = (target, text, options = {}, callback) => {
    if (typeof options === 'function') {
      callback = options;
      options = {};
    }

    try {
      let container = target;
      if (target instanceof HTMLCanvasElement) {
        container = document.createElement('div');
        Array.from(target.attributes).forEach(({ name, value }) => container.setAttribute(name, value));
        target.replaceWith(container);
      } else {
        container.replaceChildren();
      }

      new QRCodeLibrary(container, {
        text: String(text ?? ''),
        width: Number(options.width) || 256,
        height: Number(options.height) || 256,
        colorDark: options.color?.dark || '#000000',
        colorLight: options.color?.light || '#ffffff',
        correctLevel: QRCodeLibrary.CorrectLevel?.M ?? 0
      });

      const output = container.querySelector('canvas, svg, img, table') || container;
      if (typeof callback === 'function') callback(null, output);
      return output;
    } catch (error) {
      if (typeof callback === 'function') callback(error);
      return null;
    }
  };
})();
