(() => {
  const statusBox = document.getElementById('sync-status');
  const showStatus = (message) => {
    if (!statusBox) return;
    statusBox.textContent = message;
    statusBox.classList.add('visible');
    window.setTimeout(() => statusBox.classList.remove('visible'), 4200);
  };
  const productSelect = document.getElementById('product-select');
  const unitSelect = document.getElementById('unit');
  const updateUnits = () => {
    const option = productSelect?.selectedOptions?.[0];
    if (!option || !unitSelect) return;
    unitSelect.replaceChildren();
    [...new Set([option.dataset.base, option.dataset.purchase].filter(Boolean))].forEach((unit) => {
      const item = document.createElement('option'); item.value = unit; item.textContent = unit; unitSelect.append(item);
    });
  };
  productSelect?.addEventListener('change', updateUnits); updateUnits();
  const movementType = document.getElementById('movement-type');
  const direction = document.getElementById('adjustment-direction-wrap');
  const updateAdjustment = () => { if (direction && movementType) direction.hidden = movementType.value !== 'adjustment'; };
  movementType?.addEventListener('change', updateAdjustment); updateAdjustment();
  const queueKey = 'stockpro.offline.movements.encrypted.v1:' + (document.body.dataset.userId || 'anonymous');
  const legacyQueueKey = 'stockpro.offline.movements.v1:' + (document.body.dataset.userId || 'anonymous');
  const queueDbName = 'stockpro-secure-offline-v1';
  const queueStoreName = 'queues';
  const keyStoreName = 'keys';
  const queueLockName = 'stockpro-offline-queue:' + (document.body.dataset.userId || 'anonymous');
  const withQueueLock = (operation) => window.StockProQueueLock.run(queueLockName, operation);
  const canEncryptQueue = () => Boolean(window.isSecureContext && window.crypto?.subtle && window.indexedDB);
  const openQueueDb = () => new Promise((resolve, reject) => {
    if (!canEncryptQueue()) { reject(new Error('Le stockage hors connexion chiffré nécessite HTTPS.')); return; }
    const request = indexedDB.open(queueDbName, 1);
    request.onupgradeneeded = () => {
      const db = request.result;
      if (!db.objectStoreNames.contains(queueStoreName)) db.createObjectStore(queueStoreName);
      if (!db.objectStoreNames.contains(keyStoreName)) db.createObjectStore(keyStoreName);
    };
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(new Error('Impossible d’ouvrir le stockage sécurisé hors connexion.'));
  });
  const readStore = async (storeName, key) => {
    const db = await openQueueDb();
    return new Promise((resolve, reject) => {
      const request = db.transaction(storeName, 'readonly').objectStore(storeName).get(key);
      request.onsuccess = () => { resolve(request.result); db.close(); };
      request.onerror = () => { reject(new Error('Impossible de lire la file hors connexion.')); db.close(); };
    });
  };
  const writeStore = async (storeName, key, value) => {
    const db = await openQueueDb();
    return new Promise((resolve, reject) => {
      const transaction = db.transaction(storeName, 'readwrite');
      transaction.objectStore(storeName).put(value, key);
      transaction.oncomplete = () => { resolve(); db.close(); };
      transaction.onerror = () => { reject(new Error('Impossible d’enregistrer la file hors connexion.')); db.close(); };
      transaction.onabort = () => { reject(new Error('L’enregistrement sécurisé a été interrompu.')); db.close(); };
    });
  };
  const getEncryptionKey = async () => {
    let key = await readStore(keyStoreName, 'offline-sales');
    if (key) return key;
    const createdKey = await crypto.subtle.generateKey({name: 'AES-GCM', length: 256}, false, ['encrypt', 'decrypt']);
    const db = await openQueueDb();
    return new Promise((resolve, reject) => {
      const transaction = db.transaction(keyStoreName, 'readwrite');
      const store = transaction.objectStore(keyStoreName);
      const request = store.add(createdKey, 'offline-sales');
      request.onsuccess = () => { resolve(createdKey); db.close(); };
      request.onerror = async () => {
        if (request.error?.name === 'ConstraintError') {
          transaction.abort();
          try { resolve(await readStore(keyStoreName, 'offline-sales')); } catch (error) { reject(error); }
        } else { reject(new Error('Impossible de préparer la clé de chiffrement locale.')); }
        db.close();
      };
    });
  };
  const setQueue = async (queue) => {
    if (!Array.isArray(queue) || queue.length > 500) throw new Error('La file hors connexion est pleine. Synchronisez-la avant de continuer.');
    const key = await getEncryptionKey();
    const iv = crypto.getRandomValues(new Uint8Array(12));
    const encrypted = await crypto.subtle.encrypt({name: 'AES-GCM', iv}, key, new TextEncoder().encode(JSON.stringify(queue)));
    await writeStore(queueStoreName, queueKey, {version: 1, iv: Array.from(iv), data: Array.from(new Uint8Array(encrypted))});
  };
  const getQueue = async () => {
    let stored;
    try { stored = await readStore(queueStoreName, queueKey); }
    catch (error) {
      const legacyValue = localStorage.getItem(legacyQueueKey);
      if (!legacyValue) throw error;
    }
    if (stored) {
      if (stored.version !== 1 || !Array.isArray(stored.iv) || !Array.isArray(stored.data)) throw new Error('La file hors connexion est illisible.');
      const key = await getEncryptionKey();
      const decrypted = await crypto.subtle.decrypt({name: 'AES-GCM', iv: new Uint8Array(stored.iv)}, key, new Uint8Array(stored.data));
      const queue = JSON.parse(new TextDecoder().decode(decrypted));
      if (!Array.isArray(queue)) throw new Error('La file hors connexion est invalide.');
      return queue;
    }
    const legacyValue = localStorage.getItem(legacyQueueKey);
    if (!legacyValue) return [];
    let legacyQueue;
    try { legacyQueue = JSON.parse(legacyValue); } catch { legacyQueue = []; }
    if (!Array.isArray(legacyQueue)) legacyQueue = [];
    await setQueue(legacyQueue);
    localStorage.removeItem(legacyQueueKey);
    return legacyQueue;
  };
  const sendMovement = async (item) => {
    const csrfResponse = await fetch('/api/auth/csrf/', {credentials: 'same-origin'});
    if (!csrfResponse.ok) throw new Error('Session expirée, reconnectez-vous pour synchroniser.');
    const csrf = await csrfResponse.json();
    const response = await fetch('/api/inventory/movements/', {
      method: 'POST', credentials: 'same-origin',
      headers: { 'Content-Type': 'application/json', 'X-CSRFToken': csrf.csrfToken, 'Accept': 'application/json' },
      body: JSON.stringify(item.data),
    });
    if (!response.ok) { const error = await response.json(); throw new Error(error.detail || 'Envoi refusé.'); }
    return response.json();
  };
  const syncQueue = async () => {
    try {
      await withQueueLock(async () => {
        const queue = await getQueue();
        if (!queue.length || !navigator.onLine) return;
        const remaining = [];
        for (const item of queue) { try { await sendMovement(item); } catch (error) { remaining.push(item); showStatus('Synchronisation en attente : ' + error.message); } }
        await setQueue(remaining);
        if (!remaining.length) showStatus('Les mouvements hors ligne sont synchronisés.');
      });
    } catch (error) { showStatus(error.message); }
  };
  document.querySelectorAll('[data-offline-queue]').forEach((form) => {
    form.addEventListener('submit', async (event) => {
      if (navigator.onLine) return;
      if (form.elements.movement_type?.value !== 'sale') {
        event.preventDefault(); showStatus('Seules les ventes peuvent être mises en attente hors connexion.'); return;
      }
      event.preventDefault();
      const values = new FormData(form);
      const item = {data: {
        business_id: Number(values.get('business_id')), product_id: Number(values.get('product_id')),
        movement_type: 'sale', quantity: values.get('quantity'), unit: values.get('unit'),
        note: values.get('note') || '', client_id: crypto.randomUUID(),
      }};
      try {
        await withQueueLock(async () => {
          const queue = await getQueue(); queue.push(item); await setQueue(queue);
        });
      } catch (error) { showStatus(error.message); return; }
      showStatus('Vente enregistrée sur cet appareil. Elle sera synchronisée au retour du réseau.');
      form.reset(); updateUnits();
    });
  });
  window.addEventListener('online', syncQueue); syncQueue();
  if ('serviceWorker' in navigator && (location.protocol === 'https:' || location.hostname === 'localhost')) {
    navigator.serviceWorker.register('/service-worker.js').catch(() => showStatus('Le mode hors connexion n’a pas pu être préparé.'));
  }
})();

