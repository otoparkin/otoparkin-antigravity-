// Firebase Configuration
const firebaseConfig = {
    apiKey: "AIzaSyBduJ-NiePbjgPy_SzsgOQSoZWsqAD0c3Y",
    authDomain: "otoparkin.firebaseapp.com",
    projectId: "otoparkin",
    storageBucket: "otoparkin.firebasestorage.app",
    messagingSenderId: "18307216244",
    appId: "1:18307216244:web:e27ae91eafc252ec68b221"
};

// ==================== MOBILE SIDEBAR ====================
let mobileMenuToggling = false;

function toggleMobileSidebar() {
    // Debounce - çift tetiklemeyi önle (iOS Safari için)
    if (mobileMenuToggling) return;
    mobileMenuToggling = true;
    setTimeout(() => { mobileMenuToggling = false; }, 300);

    // Dashboard görünür değilse (login ekranındaysak) menüyü açma
    const dashboard = document.getElementById('dashboard');
    if (!dashboard || dashboard.style.display === 'none') {
        return;
    }

    const sidebar = document.getElementById('mobileSidebar');
    const overlay = document.getElementById('mobileSidebarOverlay');

    if (sidebar && overlay) {
        sidebar.classList.toggle('active');
        overlay.classList.toggle('active');

        // Body scroll'u kontrol et
        if (sidebar.classList.contains('active')) {
            document.body.style.overflow = 'hidden';
        } else {
            document.body.style.overflow = '';
        }
    }
}

const cloudFunctionUrl = `/api/send-notification`;
let authToken = localStorage.getItem('otoparkin_admin_token') || null;

// Helper to get field value safely (Handles both plain and wrapped/Firestore REST format)
function getFieldValue(field, type = 'string') {
    if (field === undefined || field === null) return type === 'number' ? 0 : (type === 'boolean' ? false : (type === 'array' ? [] : ''));
    if (typeof field !== 'object') return field; // It's already simplified/plain format

    // Check for Firestore REST API "wrapped" format
    if (field.stringValue !== undefined) return field.stringValue;
    if (field.integerValue !== undefined) return parseInt(field.integerValue);
    if (field.doubleValue !== undefined) return parseFloat(field.doubleValue);
    if (field.booleanValue !== undefined) return field.booleanValue;
    if (field.timestampValue !== undefined) return field.timestampValue;
    if (field.arrayValue !== undefined) return field.arrayValue.values || [];
    if (field.mapValue !== undefined) return field.mapValue.fields || {};

    // Check for Cloud Functions "Plain" format (Timestamp objects)
    if (field._seconds !== undefined) {
        return new Date(field._seconds * 1000).toISOString();
    }

    return field; // Fallback for unknown or complex objects
}

// ==================== AUTH ====================
async function login() {
    const email = document.getElementById('adminEmail').value;
    const password = document.getElementById('adminPassword').value;
    const errorDiv = document.getElementById('loginError');

    try {
        const response = await fetch(`https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${firebaseConfig.apiKey}`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
                email: email,
                password: password,
                returnSecureToken: true
            })
        });

        const data = await response.json();

        if (data.idToken) {
            authToken = data.idToken;
            localStorage.setItem('otoparkin_admin_token', authToken);
            console.log('✅ Login başarılı:', data.email);

            document.getElementById('loginScreen').style.display = 'none';
            document.getElementById('dashboard').style.display = 'flex';
            loadAllData();
        } else {
            errorDiv.textContent = 'Giriş başarısız! Email veya şifre hatalı.';
            console.error('❌ Login hatası:', data.error?.message || 'Bilinmeyen hata');
        }
    } catch (error) {
        errorDiv.textContent = 'Bir hata oluştu: ' + error.message;
    }
}

function logout() {
    authToken = null;
    localStorage.removeItem('otoparkin_admin_token');
    document.getElementById('dashboard').style.display = 'none';
    document.getElementById('loginScreen').style.display = 'flex';
}

// ==================== NAVIGATION ====================
function showSection(sectionName) {
    // Hide all sections
    document.querySelectorAll('.section').forEach(s => s.style.display = 'none');

    // Remove active class from all nav items
    document.querySelectorAll('.nav-item').forEach(item => {
        item.classList.remove('active');
        item.classList.add('text-[#617589]');
    });

    // Show selected section
    const section = document.getElementById(sectionName + 'Section');
    if (section) {
        section.style.display = 'block';
    }

    // Find and activate nav item
    const navItems = document.querySelectorAll('.nav-item');
    navItems.forEach(item => {
        if (item.onclick && item.onclick.toString().includes(sectionName)) {
            item.classList.add('active');
            item.classList.remove('text-[#617589]');
        }
    });

    // Load data for section
    if (sectionName === 'parkings') loadParkings();
    else if (sectionName === 'campaigns') loadCampaigns();
    else if (sectionName === 'users') loadUsers();
    else if (sectionName === 'reservations') loadReservations();
    else if (sectionName === 'notifications') loadNotifications();
    else if (sectionName === 'finance') loadFinance();
    else if (sectionName === 'reviews') loadReviews();
    else if (sectionName === 'occupancy') loadOccupancy();
    else if (sectionName === 'dashboard') loadDashboardStats();
}

// ==================== LOAD ALL DATA ====================
function loadAllData() {
    loadDashboardStats();
    loadParkings();
    loadUsers();
    generateChart();
}

async function loadDashboardStats() {
    // Load stats
    const [parkings, users, reservations, campaigns] = await Promise.all([
        fetchCollection('parkings'),
        fetchCollection('users'),
        fetchCollection('reservations'),
        fetchCollection('campaigns')
    ]);

    document.getElementById('statParkings').textContent = parkings.length;
    document.getElementById('statUsers').textContent = users.length;
    document.getElementById('statReservations').textContent = reservations.length;
    document.getElementById('statCampaigns').textContent = campaigns.length;

    // Load recent transactions
    loadRecentTransactions(reservations);
}

async function fetchCollection(collectionName) {
    // Relative path to bypass CORS issues on the same origin (otoparkin.web.app/api/...)
    const apiUrl = `/api/${collectionName}`;

    console.log(`📡 Fetching ${collectionName} from API via Relative Path:`, apiUrl);

    try {
        const response = await fetch(apiUrl);

        if (!response.ok) {
            console.warn(`⚠️ API Error ${response.status} for ${collectionName}. Falling back...`);
            return await fetchFirestoreDirect(collectionName);
        }

        const data = await response.json();

        if (!data.success) {
            console.warn(`⚠️ API Success:false for ${collectionName}. Falling back...`);
            return await fetchFirestoreDirect(collectionName);
        }

        console.log(`✅ ${collectionName} fetched via API: ${data.documents?.length || 0} docs`);
        return data.documents || [];
    } catch (error) {
        console.error(`❌ API Request Exception for ${collectionName}:`, error);
        return await fetchFirestoreDirect(collectionName);
    }
}

async function fetchFirestoreDirect(collectionName) {
    console.log(`🔌 Fetching ${collectionName} DIRECTLY from Firestore API...`);
    const url = `https://firestore.googleapis.com/v1/projects/${firebaseConfig.projectId}/databases/(default)/documents/${collectionName}?key=${firebaseConfig.apiKey}`;

    try {
        const headers = { 'Content-Type': 'application/json' };
        if (authToken) {
            headers['Authorization'] = `Bearer ${authToken}`;
        }

        const response = await fetch(url, { headers });
        const data = await response.json();

        if (!response.ok) {
            console.error(`❌ Firestore Direct API Error (${collectionName}):`, data);
            return [];
        }

        console.log(`✅ ${collectionName} fetched DIRECTLY: ${data.documents?.length || 0} docs`);
        return data.documents || [];
    } catch (error) {
        console.error(`❌ Firestore Direct API Exception for ${collectionName}:`, error);
        return [];
    }
}

function loadRecentTransactions(reservations) {
    const tbody = document.getElementById('recentTransactions');
    if (!reservations || reservations.length === 0) {
        tbody.innerHTML = '<tr><td colspan="5" class="px-6 py-4 text-center text-[#617589]">Henüz rezervasyon yok</td></tr>';
        return;
    }

    // Sort by date and take last 5
    const sorted = reservations.slice().sort((a, b) => {
        const dateA = a.fields.createdAt?.timestampValue || '';
        const dateB = b.fields.createdAt?.timestampValue || '';
        return dateB.localeCompare(dateA);
    }).slice(0, 5);

    tbody.innerHTML = sorted.map(doc => {
        const fields = doc.fields || {};
        const status = getFieldValue(fields.status) || 'upcoming';
        const statusBadge = getStatusBadge(status);
        const createdAtRaw = getFieldValue(fields.createdAt);
        const createdAt = createdAtRaw ? getTimeAgo(new Date(createdAtRaw)) : '-';
        const userId = getFieldValue(fields.userId) || 'Kullanıcı';
        const plate = getFieldValue(fields.vehiclePlate) || '-';
        const parkingLotName = getFieldValue(fields.parkingLotName) || '-';

        return `
            <tr class="hover:bg-gray-50 dark:hover:bg-[#232d38] transition-colors">
                <td class="px-6 py-4 whitespace-nowrap">
                    <div class="flex items-center gap-3">
                        <div class="size-8 rounded-full bg-gray-200 dark:bg-gray-700 flex items-center justify-center text-[#617589]">
                            <span class="material-symbols-outlined text-lg">person</span>
                        </div>
                        <span class="text-sm font-bold text-[#111418] dark:text-white">${userId.substring(0, 8)}...</span>
                    </div>
                </td>
                <td class="px-6 py-4 whitespace-nowrap">
                    <span class="px-2 py-1 rounded bg-gray-100 dark:bg-gray-700 border border-gray-300 dark:border-gray-600 font-mono text-sm font-bold text-[#111418] dark:text-white">${plate}</span>
                </td>
                <td class="px-6 py-4 whitespace-nowrap">
                    <span class="text-sm text-[#111418] dark:text-white">${parkingLotName}</span>
                </td>
                <td class="px-6 py-4 whitespace-nowrap">${statusBadge}</td>
                <td class="px-6 py-4 whitespace-nowrap text-right text-sm text-[#617589] dark:text-[#9ca3af]">${createdAt}</td>
            </tr>
        `;
    }).join('');
}

function getStatusBadge(status) {
    const badges = {
        'upcoming': '<span class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-medium bg-blue-100 dark:bg-blue-900/30 text-blue-700 dark:text-blue-400"><span class="w-1.5 h-1.5 rounded-full bg-blue-600 dark:bg-blue-400"></span>Bekliyor</span>',
        'active': '<span class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-medium bg-green-100 dark:bg-green-900/30 text-green-700 dark:text-green-400"><span class="w-1.5 h-1.5 rounded-full bg-green-600 dark:bg-green-400"></span>Aktif</span>',
        'completed': '<span class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-medium bg-gray-100 dark:bg-gray-700 text-gray-700 dark:text-gray-300"><span class="w-1.5 h-1.5 rounded-full bg-gray-500"></span>Tamamlandı</span>',
        'cancelled': '<span class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-medium bg-red-100 dark:bg-red-900/30 text-red-700 dark:text-red-400"><span class="w-1.5 h-1.5 rounded-full bg-red-600 dark:bg-red-400"></span>İptal</span>'
    };
    return badges[status] || badges['upcoming'];
}

function getTimeAgo(date) {
    const now = new Date();
    const diffMs = now - date;
    const diffMins = Math.floor(diffMs / 60000);
    const diffHours = Math.floor(diffMs / 3600000);
    const diffDays = Math.floor(diffMs / 86400000);

    if (diffMins < 1) return 'Az önce';
    if (diffMins < 60) return `${diffMins} dk önce`;
    if (diffHours < 24) return `${diffHours} saat önce`;
    return `${diffDays} gün önce`;
}

function generateChart() {
    const days = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
    const values = [65, 45, 80, 55, 90, 95, 75];
    const container = document.getElementById('chartContainer');

    container.innerHTML = days.map((day, i) => `
        <div class="flex flex-col items-center gap-2 flex-1 group">
            <div class="w-full bg-primary/20 dark:bg-primary/10 rounded-t-lg relative h-32 group-hover:bg-primary/30 transition-all duration-300">
                <div class="absolute bottom-0 w-full bg-primary rounded-t-lg transition-all duration-500" style="height: ${values[i]}%;"></div>
                <div class="opacity-0 group-hover:opacity-100 absolute -top-10 left-1/2 -translate-x-1/2 bg-[#111418] text-white text-xs py-1 px-2 rounded pointer-events-none transition-opacity">${values[i]}</div>
            </div>
            <span class="text-xs font-bold text-[#617589] dark:text-[#9ca3af]">${day}</span>
        </div>
    `).join('');
}

// ==================== PARKINGS ====================
let allParkings = [];

async function loadParkings() {
    try {
        allParkings = await fetchCollection('parkings');
        renderParkings(allParkings);

        // Initialize map picker after a short delay to ensure DOM is ready
        setTimeout(() => {
            initParkingMap();
            if (parkingMap) {
                parkingMap.invalidateSize();
            }
        }, 100);
    } catch (error) {
        console.error('Otoparklar yüklenemedi:', error);
    }
}

function renderParkings(parkings) {
    const parkingsList = document.getElementById('parkingsList');
    const parkingsCountText = document.getElementById('parkingsCountText');

    if (!parkings || parkings.length === 0) {
        parkingsList.innerHTML = '<tr class="hover:bg-[#f8f9fa] dark:hover:bg-[#202c38]"><td colspan="6" class="p-6 text-center text-[#617589]">Otopark bulunamadı.</td></tr>';
        parkingsCountText.textContent = 'Otopark bulunamadı';
        return;
    }

    console.log('🔄 Rendering parkings:', parkings);

    let html = '';

    parkings.forEach((doc, index) => {
        const fields = doc.fields || {};
        const id = doc.name.split('/').pop();
        const name = getFieldValue(fields.name) || 'İsimsiz';
        const address = getFieldValue(fields.address) || '-';
        const capacity = parseInt(getFieldValue(fields.capacity, 'number')) || 0;
        const available = parseInt(getFieldValue(fields.availableSpots, 'number')) || capacity;
        const used = capacity - available;
        const occupancyPercent = capacity > 0 ? Math.round((used / capacity) * 100) : 0;

        // Handle price
        let price = getFieldValue(fields.pricePerHour, 'number') || getFieldValue(fields.hourlyPrice, 'number') || 0;
        price = Number(price);

        // Determine status
        let statusBadge, barColor, usedClass;
        if (occupancyPercent >= 100) {
            statusBadge = '<span class="inline-flex items-center gap-1 rounded-full bg-red-50 dark:bg-red-900/30 px-2 py-1 text-xs font-semibold text-red-700 dark:text-red-400 border border-red-200 dark:border-red-800"><span class="size-1.5 rounded-full bg-red-500"></span>Dolu</span>';
            barColor = 'bg-red-500';
            usedClass = 'text-red-600 dark:text-red-400';
        } else if (occupancyPercent >= 80) {
            statusBadge = '<span class="inline-flex items-center gap-1 rounded-full bg-orange-50 dark:bg-orange-900/30 px-2 py-1 text-xs font-semibold text-orange-700 dark:text-orange-400 border border-orange-200 dark:border-orange-800"><span class="size-1.5 rounded-full bg-orange-500"></span>Doluyor</span>';
            barColor = 'bg-orange-500';
            usedClass = 'text-orange-600 dark:text-orange-400';
        } else {
            statusBadge = '<span class="inline-flex items-center gap-1 rounded-full bg-green-50 dark:bg-green-900/30 px-2 py-1 text-xs font-semibold text-green-700 dark:text-green-400 border border-green-200 dark:border-green-800"><span class="size-1.5 rounded-full bg-green-500"></span>Aktif</span>';
            barColor = 'bg-primary';
            usedClass = 'text-[#111418] dark:text-white';
        }

        html += `
            <tr class="group hover:bg-[#f8f9fa] dark:hover:bg-[#202c38] transition-colors">
                <td class="p-4">
                    <div class="flex items-center gap-3">
                        <div class="size-10 rounded-lg bg-blue-50 dark:bg-blue-900/20 flex items-center justify-center text-primary">
                            <span class="material-symbols-outlined">local_parking</span>
                        </div>
                        <p class="font-bold text-[#111418] dark:text-white">${name}</p>
                    </div>
                </td>
                <td class="p-4 text-sm text-[#617589] dark:text-gray-400">${address}</td>
                <td class="p-4">
                    <div class="flex flex-col gap-1">
                        <span class="text-sm font-medium ${usedClass}">${used} / ${capacity}</span>
                        <div class="h-1.5 w-24 rounded-full bg-[#f0f2f4] dark:bg-gray-700 overflow-hidden">
                            <div class="h-full ${barColor} rounded-full transition-all" style="width: ${occupancyPercent}%"></div>
                        </div>
                    </div>
                </td>
                <td class="p-4 text-sm font-medium text-[#111418] dark:text-white">₺${price.toFixed(2)}</td>
                <td class="p-4">${statusBadge}</td>
                <td class="p-4 text-right">
                    <div class="flex items-center justify-end gap-2">
                        <button onclick="editParking('${id}')" class="size-8 flex items-center justify-center rounded-lg hover:bg-gray-100 dark:hover:bg-[#374151] text-[#617589] dark:text-gray-400 transition-colors" title="Düzenle">
                            <span class="material-symbols-outlined text-[20px]">edit</span>
                        </button>
                        <button onclick="deleteParking('${id}')" class="size-8 flex items-center justify-center rounded-lg hover:bg-red-50 dark:hover:bg-red-900/20 text-[#617589] hover:text-red-600 dark:text-gray-400 dark:hover:text-red-400 transition-colors" title="Sil">
                            <span class="material-symbols-outlined text-[20px]">delete</span>
                        </button>
                    </div>
                </td>
            </tr>
        `;
    });

    parkingsList.innerHTML = html;
    parkingsCountText.textContent = `Toplam ${parkings.length} otoparktan gösteriliyor`;
}

function filterParkings() {
    const searchTerm = document.getElementById('parkingSearchInput')?.value.toLowerCase() || '';

    const filtered = allParkings.filter(doc => {
        const fields = doc.fields;
        const name = (fields.name?.stringValue || '').toLowerCase();
        const address = (fields.address?.stringValue || '').toLowerCase();
        return name.includes(searchTerm) || address.includes(searchTerm);
    });

    renderParkings(filtered);
}

function showAddParkingModal() {
    // Scroll to form panel on mobile or focus on desktop
    document.getElementById('parkingName')?.focus();
}

async function addParkingInline() {
    const nameVal = document.getElementById('parkingName')?.value;
    if (!nameVal) {
        alert('Otopark adı gerekli!');
        return;
    }

    // Önce otopark ID'si oluştur (resim yükleme için gerekli)
    const parkingId = 'parking_' + Date.now();

    // Loading göster
    const saveBtn = document.querySelector('[onclick="addParkingInline()"]');
    const originalBtnText = saveBtn?.innerHTML;
    if (saveBtn) {
        saveBtn.innerHTML = '<span class="animate-spin">⏳</span> Yükleniyor...';
        saveBtn.disabled = true;
    }

    try {
        // Resimleri yükle
        let imageUrls = [];
        if (pendingParkingImages.length > 0) {
            imageUrls = await uploadParkingImages(parkingId);
        }

        // Firestore için images array formatı
        const imagesArray = imageUrls.map(url => ({ stringValue: url }));

        // Çalışma saatlerini topla
        const workingHours = {
            monday: {
                open: document.getElementById('parkingHourMonOpen')?.value || '08:00',
                close: document.getElementById('parkingHourMonClose')?.value || '22:00',
                closed: document.getElementById('parkingHourMonClosed')?.checked || false
            },
            tuesday: {
                open: document.getElementById('parkingHourTueOpen')?.value || '08:00',
                close: document.getElementById('parkingHourTueClose')?.value || '22:00',
                closed: document.getElementById('parkingHourTueClosed')?.checked || false
            },
            wednesday: {
                open: document.getElementById('parkingHourWedOpen')?.value || '08:00',
                close: document.getElementById('parkingHourWedClose')?.value || '22:00',
                closed: document.getElementById('parkingHourWedClosed')?.checked || false
            },
            thursday: {
                open: document.getElementById('parkingHourThuOpen')?.value || '08:00',
                close: document.getElementById('parkingHourThuClose')?.value || '22:00',
                closed: document.getElementById('parkingHourThuClosed')?.checked || false
            },
            friday: {
                open: document.getElementById('parkingHourFriOpen')?.value || '08:00',
                close: document.getElementById('parkingHourFriClose')?.value || '23:00',
                closed: document.getElementById('parkingHourFriClosed')?.checked || false
            },
            saturday: {
                open: document.getElementById('parkingHourSatOpen')?.value || '10:00',
                close: document.getElementById('parkingHourSatClose')?.value || '23:00',
                closed: document.getElementById('parkingHourSatClosed')?.checked || false
            },
            sunday: {
                open: document.getElementById('parkingHourSunOpen')?.value || '10:00',
                close: document.getElementById('parkingHourSunClose')?.value || '20:00',
                closed: document.getElementById('parkingHourSunClosed')?.checked || false
            }
        };

        // Fiyatlandırma bilgilerini topla
        const pricing = {
            hour1: parseFloat(document.getElementById('parkingPrice1h')?.value) || 20,
            hour3: parseFloat(document.getElementById('parkingPrice3h')?.value) || 35,
            hour6: parseFloat(document.getElementById('parkingPrice6h')?.value) || 50,
            daily: parseFloat(document.getElementById('parkingPriceDaily')?.value) || 80
        };

        // Yeni Alanları Topla
        const isIndoor = document.getElementById('parkingType')?.value === 'indoor';
        const hasWash = document.getElementById('featureWash')?.checked || false;
        const hasCharging = document.getElementById('featureCharging')?.checked || false;
        const hasToilet = document.getElementById('featureToilet')?.checked || false;
        const hasCamera = document.getElementById('featureCamera')?.checked || false;
        const hasDisabled = document.getElementById('featureDisabled')?.checked || false;

        // Firestore için workingHours formatı
        const workingHoursFirestore = {};
        for (const [day, hours] of Object.entries(workingHours)) {
            workingHoursFirestore[day] = {
                mapValue: {
                    fields: {
                        open: { stringValue: hours.open },
                        close: { stringValue: hours.close },
                        closed: { booleanValue: hours.closed }
                    }
                }
            };
        }

        const parking = {
            fields: {
                name: { stringValue: nameVal },
                address: { stringValue: document.getElementById('parkingAddress')?.value || '' },
                capacity: { integerValue: parseInt(document.getElementById('parkingCapacity')?.value) || 0 },
                availableSpots: { integerValue: parseInt(document.getElementById('parkingCapacity')?.value) || 0 },
                pricePerHour: { doubleValue: parseFloat(document.getElementById('parkingPrice')?.value) || 0 },
                latitude: { doubleValue: parseFloat(document.getElementById('parkingLat')?.value) || 41.0082 },
                longitude: { doubleValue: parseFloat(document.getElementById('parkingLng')?.value) || 28.9784 },
                createdAt: { timestampValue: new Date().toISOString() },
                images: { arrayValue: { values: imagesArray } },
                coverImage: { stringValue: imageUrls.length > 0 ? imageUrls[0] : '' },
                workingHours: { mapValue: { fields: workingHoursFirestore } },
                pricing: {
                    mapValue: {
                        fields: {
                            hour1: { doubleValue: pricing.hour1 },
                            hour3: { doubleValue: pricing.hour3 },
                            hour6: { doubleValue: pricing.hour6 },
                            daily: { doubleValue: pricing.daily }
                        }
                    }
                },
                isIndoor: { booleanValue: isIndoor },
                hasWash: { booleanValue: hasWash },
                hasCharging: { booleanValue: hasCharging },
                hasToilet: { booleanValue: hasToilet },
                hasCamera: { booleanValue: hasCamera },
                hasDisabled: { booleanValue: hasDisabled }
            }
        };

        const url = `https://firestore.googleapis.com/v1/projects/${firebaseConfig.projectId}/databases/(default)/documents/parkings`;

        const headers = { 'Content-Type': 'application/json' };
        if (authToken) {
            headers['Authorization'] = `Bearer ${authToken}`;
        }

        const response = await fetch(url, {
            method: 'POST',
            headers: headers,
            body: JSON.stringify(parking)
        });

        if (response.ok) {
            alert(`✅ Otopark başarıyla eklendi! (${imageUrls.length} resim yüklendi)`);
            clearParkingForm();
            clearParkingImages();
            loadParkings();
            loadDashboardStats();
        } else {
            throw new Error('Kayıt başarısız');
        }
    } catch (error) {
        alert('❌ Hata: ' + error.message);
    } finally {
        // Butonu eski haline getir
        if (saveBtn) {
            saveBtn.innerHTML = originalBtnText || 'Kaydet';
            saveBtn.disabled = false;
        }
    }
}

// ==================== PARKING IMAGE UPLOAD ====================
let pendingParkingImages = []; // Base64 encoded images waiting to be uploaded

function handleParkingImageSelect(event) {
    const files = event.target.files;
    if (!files || files.length === 0) return;

    const previewContainer = document.getElementById('parkingImagePreview');

    Array.from(files).forEach((file, index) => {
        if (file.size > 5 * 1024 * 1024) {
            alert(`${file.name} dosyası çok büyük (maks. 5MB)`);
            return;
        }

        const reader = new FileReader();
        reader.onload = (e) => {
            const base64 = e.target.result;
            pendingParkingImages.push({
                name: file.name,
                base64: base64,
                type: file.type
            });

            // Preview göster
            const imgIndex = pendingParkingImages.length - 1;
            const previewHtml = `
                <div class="relative group" id="parking-img-preview-${imgIndex}">
                    <img src="${base64}" class="w-full h-20 object-cover rounded-lg border border-gray-200 dark:border-gray-700" />
                    ${imgIndex === 0 ? '<span class="absolute top-1 left-1 bg-primary text-white text-[10px] px-1.5 py-0.5 rounded font-bold">Kapak</span>' : ''}
                    <button onclick="removeParkingImage(${imgIndex})" class="absolute top-1 right-1 bg-red-500 text-white rounded-full w-5 h-5 flex items-center justify-center opacity-0 group-hover:opacity-100 transition-opacity">
                        <span class="material-symbols-outlined text-sm">close</span>
                    </button>
                </div>
            `;
            previewContainer.insertAdjacentHTML('beforeend', previewHtml);
        };
        reader.readAsDataURL(file);
    });

    // Input'u temizle (aynı dosyayı tekrar seçebilmek için)
    event.target.value = '';
}

function removeParkingImage(index) {
    pendingParkingImages.splice(index, 1);
    refreshParkingImagePreviews();
}

function refreshParkingImagePreviews() {
    const previewContainer = document.getElementById('parkingImagePreview');
    previewContainer.innerHTML = '';

    pendingParkingImages.forEach((img, index) => {
        const previewHtml = `
            <div class="relative group" id="parking-img-preview-${index}">
                <img src="${img.base64}" class="w-full h-20 object-cover rounded-lg border border-gray-200 dark:border-gray-700" />
                ${index === 0 ? '<span class="absolute top-1 left-1 bg-primary text-white text-[10px] px-1.5 py-0.5 rounded font-bold">Kapak</span>' : ''}
                <button onclick="removeParkingImage(${index})" class="absolute top-1 right-1 bg-red-500 text-white rounded-full w-5 h-5 flex items-center justify-center opacity-0 group-hover:opacity-100 transition-opacity">
                    <span class="material-symbols-outlined text-sm">close</span>
                </button>
            </div>
        `;
        previewContainer.insertAdjacentHTML('beforeend', previewHtml);
    });
}

async function uploadParkingImages(parkingId) {
    if (pendingParkingImages.length === 0) return [];

    const uploadedUrls = [];
    const storageBucket = 'otoparkin.appspot.com';

    for (let i = 0; i < pendingParkingImages.length; i++) {
        const img = pendingParkingImages[i];
        const fileName = `parkings/${parkingId}/${Date.now()}_${i}.jpg`;

        try {
            // Base64'ten blob'a çevir
            const base64Data = img.base64.split(',')[1];
            const byteCharacters = atob(base64Data);
            const byteNumbers = new Array(byteCharacters.length);
            for (let j = 0; j < byteCharacters.length; j++) {
                byteNumbers[j] = byteCharacters.charCodeAt(j);
            }
            const byteArray = new Uint8Array(byteNumbers);
            const blob = new Blob([byteArray], { type: img.type || 'image/jpeg' });

            // Firebase Storage'a yükle
            const uploadUrl = `https://firebasestorage.googleapis.com/v0/b/${storageBucket}/o?name=${encodeURIComponent(fileName)}`;

            const response = await fetch(uploadUrl, {
                method: 'POST',
                headers: {
                    'Content-Type': img.type || 'image/jpeg'
                },
                body: blob
            });

            if (response.ok) {
                const data = await response.json();
                // Public URL oluştur
                const publicUrl = `https://firebasestorage.googleapis.com/v0/b/${storageBucket}/o/${encodeURIComponent(data.name)}?alt=media`;
                uploadedUrls.push(publicUrl);
                console.log(`✅ Resim yüklendi: ${publicUrl}`);
            } else {
                console.error('Resim yüklenemedi:', await response.text());
            }
        } catch (error) {
            console.error('Resim yükleme hatası:', error);
        }
    }

    return uploadedUrls;
}

function clearParkingImages() {
    pendingParkingImages = [];
    const previewContainer = document.getElementById('parkingImagePreview');
    if (previewContainer) previewContainer.innerHTML = '';
}

window.handleParkingImageSelect = handleParkingImageSelect;
window.removeParkingImage = removeParkingImage;

// ==================== MAP PICKER ====================
let parkingMap = null;
let parkingMarker = null;

function initParkingMap() {
    if (parkingMap) return; // Already initialized

    const mapContainer = document.getElementById('parkingMapPicker');
    if (!mapContainer) return;

    // Initialize map centered on Istanbul
    parkingMap = L.map('parkingMapPicker').setView([41.0082, 28.9784], 12);

    // Add OpenStreetMap tiles
    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
        attribution: '© OpenStreetMap contributors'
    }).addTo(parkingMap);

    // Add click handler
    parkingMap.on('click', function (e) {
        const lat = e.latlng.lat.toFixed(6);
        const lng = e.latlng.lng.toFixed(6);

        // Update input fields
        document.getElementById('parkingLat').value = lat;
        document.getElementById('parkingLng').value = lng;

        // Update or create marker
        if (parkingMarker) {
            parkingMarker.setLatLng(e.latlng);
        } else {
            parkingMarker = L.marker(e.latlng, {
                icon: L.divIcon({
                    className: 'custom-marker',
                    html: '<div style="background: #137fec; width: 30px; height: 30px; border-radius: 50%; border: 3px solid white; box-shadow: 0 2px 8px rgba(0,0,0,0.3); display: flex; align-items: center; justify-content: center;"><span style="color: white; font-size: 14px;">P</span></div>',
                    iconSize: [30, 30],
                    iconAnchor: [15, 15]
                })
            }).addTo(parkingMap);
        }
    });
}

function clearParkingForm() {
    document.getElementById('parkingName').value = '';
    document.getElementById('parkingAddress').value = '';
    document.getElementById('parkingCapacity').value = '';
    document.getElementById('parkingPrice').value = '';
    document.getElementById('parkingLat').value = '';
    document.getElementById('parkingLng').value = '';

    // Remove marker if exists
    if (parkingMarker && parkingMap) {
        parkingMap.removeLayer(parkingMarker);
        parkingMarker = null;
    }

    // Resimleri temizle
    clearParkingImages();

    // Yeni alanları temizle
    if (document.getElementById('parkingType')) document.getElementById('parkingType').value = 'open';
    if (document.getElementById('featureWash')) document.getElementById('featureWash').checked = false;
    if (document.getElementById('featureCharging')) document.getElementById('featureCharging').checked = false;
    if (document.getElementById('featureToilet')) document.getElementById('featureToilet').checked = false;
    if (document.getElementById('featureCamera')) document.getElementById('featureCamera').checked = false;
    if (document.getElementById('featureDisabled')) document.getElementById('featureDisabled').checked = false;
}

async function addParking() {
    // Legacy function for modal - calls inline version
    await addParkingInline();
}

async function deleteParking(id) {
    if (!confirm('Bu otoparkı silmek istediğinize emin misiniz?')) return;

    const url = `https://firestore.googleapis.com/v1/projects/${firebaseConfig.projectId}/databases/(default)/documents/parkings/${id}`;

    try {
        const headers = {};
        if (authToken) {
            headers['Authorization'] = `Bearer ${authToken}`;
        }
        await fetch(url, { method: 'DELETE', headers: headers });
        alert('✅ Otopark silindi!');
        loadParkings();
        loadDashboardStats();
    } catch (error) {
        alert('❌ Hata: ' + error.message);
    }
}

// ==================== PARKING EDIT ====================
let currentEditParkingId = null;
let currentEditParkingDoc = null;

function editParking(id) {
    // Otopark verisini bul
    const parkingDoc = allParkings.find(doc => doc.name.endsWith('/' + id));
    if (!parkingDoc) {
        alert('Otopark bulunamadı!');
        return;
    }

    currentEditParkingId = id;
    currentEditParkingDoc = parkingDoc;
    const fields = parkingDoc.fields;

    // Form alanlarını doldur
    document.getElementById('editParkingId').textContent = '#' + id;
    document.getElementById('editParkingName').value = fields.name?.stringValue || '';
    document.getElementById('editParkingAddress').value = fields.address?.stringValue || '';
    document.getElementById('editParkingCapacity').value = parseInt(fields.capacity?.integerValue) || 0;
    document.getElementById('editParkingAvailable').value = parseInt(fields.availableSpots?.integerValue) || 0;

    // Fiyat
    let price = 0;
    if (fields.pricePerHour?.doubleValue) price = fields.pricePerHour.doubleValue;
    else if (fields.pricePerHour?.integerValue) price = parseInt(fields.pricePerHour.integerValue);
    document.getElementById('editParkingPrice').value = price;

    // Fiyatlandırma
    const pricing = fields.pricing?.mapValue?.fields;
    document.getElementById('editPrice1h').value = pricing?.hour1?.doubleValue || pricing?.hour1?.integerValue || 20;
    document.getElementById('editPrice3h').value = pricing?.hour3?.doubleValue || pricing?.hour3?.integerValue || 35;
    document.getElementById('editPrice6h').value = pricing?.hour6?.doubleValue || pricing?.hour6?.integerValue || 50;
    document.getElementById('editPriceDaily').value = pricing?.daily?.doubleValue || pricing?.daily?.integerValue || 80;

    // Otopark Tipi ve Ek Hizmetler
    document.getElementById('editParkingType').value = fields.isIndoor?.booleanValue ? 'indoor' : 'open';
    document.getElementById('editFeatureWash').checked = fields.hasWash?.booleanValue || false;
    document.getElementById('editFeatureCharging').checked = fields.hasCharging?.booleanValue || false;
    document.getElementById('editFeatureToilet').checked = fields.hasToilet?.booleanValue || false;
    document.getElementById('editFeatureCamera').checked = fields.hasCamera?.booleanValue || false;
    document.getElementById('editFeatureDisabled').checked = fields.hasDisabled?.booleanValue || false;

    // Çalışma saatleri
    renderEditWorkingHours(fields.workingHours?.mapValue?.fields);

    // Modalı göster
    document.getElementById('parkingEditModal').classList.remove('hidden');
}

function renderEditWorkingHours(workingHoursData) {
    const container = document.getElementById('editWorkingHoursContainer');
    const days = [
        { key: 'monday', label: 'Pazartesi' },
        { key: 'tuesday', label: 'Salı' },
        { key: 'wednesday', label: 'Çarşamba' },
        { key: 'thursday', label: 'Perşembe' },
        { key: 'friday', label: 'Cuma' },
        { key: 'saturday', label: 'Cumartesi' },
        { key: 'sunday', label: 'Pazar' }
    ];

    let html = '';
    days.forEach(day => {
        const dayData = workingHoursData?.[day.key]?.mapValue?.fields;
        const open = dayData?.open?.stringValue || '08:00';
        const close = dayData?.close?.stringValue || '22:00';
        const closed = dayData?.closed?.booleanValue || false;

        html += `
            <div class="grid grid-cols-[1fr_auto_auto_auto] gap-2 items-center py-1">
                <span class="text-xs text-gray-700 dark:text-gray-300 font-medium">${day.label}</span>
                <input id="editHour${day.key}Open" type="time" value="${open}" class="h-7 w-16 rounded border border-gray-300 dark:border-gray-600 bg-white dark:bg-gray-700 px-1 text-xs focus:border-primary outline-none"/>
                <input id="editHour${day.key}Close" type="time" value="${close}" class="h-7 w-16 rounded border border-gray-300 dark:border-gray-600 bg-white dark:bg-gray-700 px-1 text-xs focus:border-primary outline-none"/>
                <div class="w-8 flex justify-center">
                    <input id="editHour${day.key}Closed" type="checkbox" ${closed ? 'checked' : ''} class="rounded border-gray-300 text-primary focus:ring-primary h-4 w-4"/>
                </div>
            </div>
        `;
    });

    container.innerHTML = html;
}

function closeEditParkingModal() {
    document.getElementById('parkingEditModal').classList.add('hidden');
    currentEditParkingId = null;
    currentEditParkingDoc = null;
}

async function saveEditedParking() {
    if (!currentEditParkingId) return;

    const days = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];

    // Çalışma saatlerini topla
    const workingHoursFirestore = {};
    days.forEach(day => {
        workingHoursFirestore[day] = {
            mapValue: {
                fields: {
                    open: { stringValue: document.getElementById(`editHour${day}Open`)?.value || '08:00' },
                    close: { stringValue: document.getElementById(`editHour${day}Close`)?.value || '22:00' },
                    closed: { booleanValue: document.getElementById(`editHour${day}Closed`)?.checked || false }
                }
            }
        };
    });

    const updateData = {
        fields: {
            name: { stringValue: document.getElementById('editParkingName').value },
            address: { stringValue: document.getElementById('editParkingAddress').value },
            capacity: { integerValue: parseInt(document.getElementById('editParkingCapacity').value) || 0 },
            availableSpots: { integerValue: parseInt(document.getElementById('editParkingAvailable').value) || 0 },
            pricePerHour: { doubleValue: parseFloat(document.getElementById('editParkingPrice').value) || 0 },
            workingHours: { mapValue: { fields: workingHoursFirestore } },
            pricing: {
                mapValue: {
                    fields: {
                        hour1: { doubleValue: parseFloat(document.getElementById('editPrice1h').value) || 20 },
                        hour3: { doubleValue: parseFloat(document.getElementById('editPrice3h').value) || 35 },
                        hour6: { doubleValue: parseFloat(document.getElementById('editPrice6h').value) || 50 },
                        daily: { doubleValue: parseFloat(document.getElementById('editPriceDaily').value) || 80 }
                    }
                }
            },
            isIndoor: { booleanValue: document.getElementById('editParkingType')?.value === 'indoor' },
            hasWash: { booleanValue: document.getElementById('editFeatureWash')?.checked || false },
            hasCharging: { booleanValue: document.getElementById('editFeatureCharging')?.checked || false },
            hasToilet: { booleanValue: document.getElementById('editFeatureToilet')?.checked || false },
            hasCamera: { booleanValue: document.getElementById('editFeatureCamera')?.checked || false },
            hasDisabled: { booleanValue: document.getElementById('editFeatureDisabled')?.checked || false }
        }
    };

    // Mevcut alanları koru (latitude, longitude, images, coverImage, createdAt)
    const existingFields = currentEditParkingDoc.fields;
    if (existingFields.latitude) updateData.fields.latitude = existingFields.latitude;
    if (existingFields.longitude) updateData.fields.longitude = existingFields.longitude;
    if (existingFields.images) updateData.fields.images = existingFields.images;
    if (existingFields.coverImage) updateData.fields.coverImage = existingFields.coverImage;
    if (existingFields.createdAt) updateData.fields.createdAt = existingFields.createdAt;

    const url = `https://firestore.googleapis.com/v1/projects/${firebaseConfig.projectId}/databases/(default)/documents/parkings/${currentEditParkingId}`;

    try {
        const headers = { 'Content-Type': 'application/json' };
        if (authToken) {
            headers['Authorization'] = `Bearer ${authToken}`;
        }

        const response = await fetch(url, {
            method: 'PATCH',
            headers: headers,
            body: JSON.stringify(updateData)
        });

        if (response.ok) {
            alert('✅ Otopark güncellendi!');
            closeEditParkingModal();
            loadParkings();
        } else {
            const errorData = await response.json();
            throw new Error(errorData.error?.message || 'Güncelleme başarısız');
        }
    } catch (error) {
        console.error('Otopark güncelleme hatası:', error);
        alert('❌ Hata: ' + error.message);
    }
}

window.editParking = editParking;
window.closeEditParkingModal = closeEditParkingModal;
window.saveEditedParking = saveEditedParking;

// ==================== USERS ====================
let allUsers = [];

async function loadUsers() {
    try {
        allUsers = await fetchCollection('users');
        renderUsers(allUsers);
    } catch (error) {
        console.error('Kullanıcılar yüklenemedi:', error);
    }
}

function renderUsers(users) {
    const usersList = document.getElementById('usersList');

    if (!users || users.length === 0) {
        usersList.innerHTML = '<p class="p-6 text-[#617589]">Kullanıcı bulunamadı.</p>';
        return;
    }

    let html = `
        <table class="w-full min-w-[800px] text-left border-collapse">
            <thead>
                <tr class="bg-[#f8f9fa] dark:bg-[#232d38] border-b border-[#e5e7eb] dark:border-[#2f3b47]">
                    <th class="p-4 text-xs font-bold text-[#617589] uppercase tracking-wider">Kullanıcı</th>
                    <th class="p-4 text-xs font-bold text-[#617589] uppercase tracking-wider">Rol</th>
                    <th class="p-4 text-xs font-bold text-[#617589] uppercase tracking-wider">Araç Sayısı</th>
                    <th class="p-4 text-xs font-bold text-[#617589] uppercase tracking-wider">Kayıt Tarihi</th>
                    <th class="p-4 text-xs font-bold text-[#617589] uppercase tracking-wider">Durum</th>
                    <th class="p-4 text-right text-xs font-bold text-[#617589] uppercase tracking-wider">İşlemler</th>
                </tr>
            </thead>
            <tbody class="divide-y divide-[#e5e7eb] dark:divide-[#2f3b47]">
    `;

    users.forEach(doc => {
        const fields = doc.fields || {};
        const id = doc.name.split('/').pop();
        const firstName = getFieldValue(fields.firstName);
        const lastName = getFieldValue(fields.lastName);
        const fullName = `${firstName} ${lastName}`.trim() || 'İsimsiz';
        const email = getFieldValue(fields.email) || '-';
        const isAdmin = getFieldValue(fields.isAdmin, 'boolean');
        const vehicleCount = getFieldValue(fields.vehicles, 'array').length || 0;
        const createdAtRaw = getFieldValue(fields.createdAt);
        const createdAt = createdAtRaw ? new Date(createdAtRaw).toLocaleDateString('tr-TR', { day: 'numeric', month: 'short', year: 'numeric' }) : '-';

        // Get initials for avatar
        const initials = ((firstName.charAt(0) || '') + (lastName.charAt(0) || '')).toUpperCase() || 'K';
        const colors = ['bg-blue-100 text-blue-600', 'bg-purple-100 text-purple-600', 'bg-pink-100 text-pink-600', 'bg-green-100 text-green-600', 'bg-orange-100 text-orange-600'];
        const colorClass = colors[fullName.length % colors.length];
        const profileImageUrl = getFieldValue(fields.profileImageUrl);

        let avatarHtml = `<div class="size-10 rounded-full ${colorClass} flex items-center justify-center font-bold text-sm border">${initials}</div>`;
        if (profileImageUrl) {
            avatarHtml = `<img src="${profileImageUrl}" class="size-10 rounded-full object-cover border" onerror="this.src='https://ui-avatars.com/api/?name=${encodeURIComponent(fullName)}&background=random'">`;
        }

        const roleBadge = isAdmin
            ? '<div class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full bg-purple-50 dark:bg-purple-900/20 text-purple-600 dark:text-purple-300 text-xs font-bold border border-purple-100 dark:border-purple-800/30"><span class="material-symbols-outlined text-[14px]">shield_person</span>Yönetici</div>'
            : '<span class="text-sm text-[#111418] dark:text-white">Standart</span>';

        const statusBadge = '<div class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full bg-green-50 dark:bg-green-900/20 text-green-600 dark:text-green-400 text-xs font-bold border border-green-100 dark:border-green-800/30"><span class="size-1.5 rounded-full bg-green-500 animate-pulse"></span>Aktif</div>';

        html += `
            <tr class="group hover:bg-[#fcfdfd] dark:hover:bg-[#232d38] transition-colors">
                 <td class="p-4">
                    <div class="flex items-center gap-3">
                        ${avatarHtml}
                        <div class="flex flex-col">
                            <span class="text-[#111418] dark:text-white font-semibold text-sm">${fullName}</span>
                            <span class="text-[#617589] text-xs">${email}</span>
                        </div>
                    </div>
                </td>
                <td class="p-4">${roleBadge}</td>
                <td class="p-4 text-sm text-[#111418] dark:text-white font-medium">${vehicleCount} Araç</td>
                <td class="p-4 text-sm text-[#617589]">${createdAt}</td>
                <td class="p-4">${statusBadge}</td>
                <td class="p-4 text-right">
                    <button onclick="showUserDetail('${doc.name}')" class="inline-flex items-center gap-2 px-3 py-1.5 rounded-lg bg-primary/10 hover:bg-primary/20 text-primary text-xs font-bold transition-colors">
                        Detay
                    </button>
                </td>
            </tr>
        `;
    });

    html += '</tbody></table>';

    // Add pagination info
    html += `
        <div class="px-4 py-3 border-t border-[#e5e7eb] dark:border-[#2f3b47] flex items-center justify-between bg-[#fcfdfd] dark:bg-[#1a222b]">
            <p class="text-sm text-[#617589]">
                Toplam <span class="font-bold text-[#111418] dark:text-white">${users.length}</span> kullanıcı gösteriliyor
            </p>
        </div>
    `;

    usersList.innerHTML = html;
}

function filterUsers() {
    const searchTerm = document.getElementById('userSearchInput')?.value.toLowerCase() || '';
    const statusFilter = document.getElementById('userStatusFilter')?.value || '';

    const filtered = allUsers.filter(doc => {
        const fields = doc.fields;
        const fullName = `${fields.firstName?.stringValue || ''} ${fields.lastName?.stringValue || ''}`.toLowerCase();
        const email = (fields.email?.stringValue || '').toLowerCase();
        const phone = (fields.phoneNumber?.stringValue || '').toLowerCase();

        const matchesSearch = fullName.includes(searchTerm) || email.includes(searchTerm) || phone.includes(searchTerm);

        // For now, all users are considered active
        const matchesStatus = !statusFilter || statusFilter === 'active';

        return matchesSearch && matchesStatus;
    });

    renderUsers(filtered);
}

async function deleteUser(id) {
    if (!confirm('Bu kullanıcıyı silmek istediğinize emin misiniz?')) return;

    const url = `https://firestore.googleapis.com/v1/projects/${firebaseConfig.projectId}/databases/(default)/documents/users/${id}`;

    try {
        const headers = {};
        if (authToken) {
            headers['Authorization'] = `Bearer ${authToken}`;
        }
        await fetch(url, { method: 'DELETE', headers: headers });
        alert('✅ Kullanıcı silindi!');
        closeUserDetail();
        loadUsers();
        loadDashboardStats();
    } catch (error) {
        alert('❌ Hata: ' + error.message);
    }
}

let currentUserDocPath = null;

function showUserDetail(docPath) {
    currentUserDocPath = docPath;

    // Find user in allUsers array
    const userDoc = allUsers.find(doc => doc.name === docPath);
    if (!userDoc) {
        alert('Kullanıcı bulunamadı!');
        return;
    }

    const fields = userDoc.fields;
    const firstName = fields.firstName?.stringValue || '';
    const lastName = fields.lastName?.stringValue || '';
    const fullName = `${firstName} ${lastName}`.trim() || 'İsimsiz';
    const email = fields.email?.stringValue || '-';
    // Check both 'phone' and 'phoneNumber' field names
    const phone = fields.phone?.stringValue || fields.phoneNumber?.stringValue || '-';
    const isAdmin = fields.isAdmin?.booleanValue || false;
    const createdAt = fields.createdAt?.timestampValue
        ? new Date(fields.createdAt.timestampValue).toLocaleDateString('tr-TR', { day: 'numeric', month: 'long', year: 'numeric' })
        : '-';
    const birthDate = fields.birthDate?.timestampValue
        ? new Date(fields.birthDate.timestampValue).toLocaleDateString('tr-TR', { day: 'numeric', month: 'long', year: 'numeric' })
        : '-';

    // Get initials
    const initials = (firstName.charAt(0) + lastName.charAt(0)).toUpperCase() || 'K';
    const profileImageUrl = fields.profileImageUrl?.stringValue || '';

    // Populate panel
    const avatarEl = document.getElementById('userDetailAvatar');
    if (profileImageUrl) {
        avatarEl.innerHTML = `<img src="${profileImageUrl}" class="w-full h-full rounded-full object-cover" onerror="this.textContent='${initials}'">`;
    } else {
        avatarEl.textContent = initials;
    }
    document.getElementById('userDetailName').textContent = fullName;
    document.getElementById('userDetailEmail').textContent = email;
    document.getElementById('userDetailPhone').textContent = phone;
    document.getElementById('userDetailCreatedAt').textContent = createdAt;
    document.getElementById('userDetailBirthDate').textContent = birthDate;

    // Role badge
    const roleBadgeEl = document.getElementById('userDetailRoleBadge');
    if (isAdmin) {
        roleBadgeEl.className = 'px-2.5 py-1 rounded-full bg-purple-50 dark:bg-purple-900/20 text-purple-600 dark:text-purple-300 text-xs font-bold border border-purple-100 dark:border-purple-800/30';
        roleBadgeEl.textContent = 'Yönetici';
    } else {
        roleBadgeEl.className = 'px-2.5 py-1 rounded-full bg-gray-100 dark:bg-gray-700 text-gray-600 dark:text-gray-300 text-xs font-bold';
        roleBadgeEl.textContent = 'Standart';
    }

    // Status badge (all active for now)
    const statusBadgeEl = document.getElementById('userDetailStatusBadge');
    statusBadgeEl.className = 'px-2.5 py-1 rounded-full bg-green-50 dark:bg-green-900/20 text-green-600 dark:text-green-400 text-xs font-bold border border-green-100 dark:border-green-800/30';
    statusBadgeEl.textContent = 'Aktif';

    // Vehicles
    const vehiclesEl = document.getElementById('userDetailVehicles');
    const vehicles = fields.vehicles?.arrayValue?.values || [];

    if (vehicles.length > 0) {
        vehiclesEl.innerHTML = vehicles.map(v => {
            const plate = v.mapValue?.fields?.plate?.stringValue || v.stringValue || 'Plaka yok';
            const brand = v.mapValue?.fields?.brand?.stringValue || '';
            const model = v.mapValue?.fields?.model?.stringValue || '';
            const vehicleInfo = brand && model ? `${brand} ${model}` : '';

            return `
                <div class="flex items-center gap-3 p-3 rounded-lg bg-[#f6f7f8] dark:bg-gray-800/50 border border-[#f0f2f4] dark:border-gray-800">
                    <div class="size-10 rounded-lg bg-blue-50 dark:bg-blue-900/20 flex items-center justify-center text-blue-600 dark:text-blue-400">
                        <span class="material-symbols-outlined">directions_car</span>
                    </div>
                    <div>
                        <p class="text-[#111418] dark:text-white font-bold text-sm">${plate}</p>
                        ${vehicleInfo ? `<p class="text-[#617589] text-xs">${vehicleInfo}</p>` : ''}
                    </div>
                </div>
            `;
        }).join('');
    } else {
        vehiclesEl.innerHTML = '<p class="text-[#617589] text-sm">Kayıtlı araç yok</p>';
    }

    // Set up delete button
    const docId = docPath.split('/').pop();
    document.getElementById('userDetailDeleteBtn').onclick = () => deleteUser(docId);

    // Show panel
    document.getElementById('userDetailPanel').style.display = 'flex';
}

function closeUserDetail() {
    document.getElementById('userDetailPanel').style.display = 'none';
    currentUserDocPath = null;
}

// ==================== RESERVATIONS ====================
let allReservations = [];
let reservationCurrentPage = 1;
const reservationsPerPage = 10;

async function loadReservations() {
    try {
        allReservations = await fetchCollection('reservations');

        updateReservationStats();
        filterReservationsTable();
    } catch (error) {
        console.error('Rezervasyonlar yüklenemedi:', error);
    }
}

function updateReservationStats() {
    let active = 0, pending = 0, cancelled = 0;

    allReservations.forEach(doc => {
        const status = doc.fields?.status?.stringValue || 'upcoming';
        if (status === 'active') active++;
        else if (status === 'upcoming') pending++;
        else if (status === 'cancelled') cancelled++;
    });

    const activeEl = document.getElementById('resStatActive');
    const pendingEl = document.getElementById('resStatPending');
    const cancelledEl = document.getElementById('resStatCancelled');

    if (activeEl) activeEl.textContent = active;
    if (pendingEl) pendingEl.textContent = pending;
    if (cancelledEl) cancelledEl.textContent = cancelled;
}

function filterReservationsTable() {
    const searchInput = document.getElementById('reservationSearchInput');
    const statusFilter = document.getElementById('reservationStatusFilter');

    const searchTerm = searchInput?.value?.toLowerCase() || '';
    const statusValue = statusFilter?.value || '';

    let filtered = allReservations.filter(doc => {
        const fields = doc.fields || {};
        const parkingName = fields.parkingLotName?.stringValue?.toLowerCase() || '';
        const plate = fields.vehiclePlate?.stringValue?.toLowerCase() || '';
        const status = fields.status?.stringValue || 'upcoming';

        // Search filter
        const matchesSearch = !searchTerm ||
            parkingName.includes(searchTerm) ||
            plate.includes(searchTerm);

        // Status filter
        const matchesStatus = !statusValue || status === statusValue;

        return matchesSearch && matchesStatus;
    });

    // Sort by date (newest first)
    filtered.sort((a, b) => {
        const dateA = a.fields?.startDate?.timestampValue || '';
        const dateB = b.fields?.startDate?.timestampValue || '';
        return dateB.localeCompare(dateA);
    });

    renderReservationsTable(filtered);
}

function renderReservationsTable(reservations) {
    const tableBody = document.getElementById('reservationsTableBody');
    const paginationInfo = document.getElementById('reservationPaginationInfo');
    const paginationButtons = document.getElementById('reservationPaginationButtons');

    if (!tableBody) return;

    if (!reservations || reservations.length === 0) {
        tableBody.innerHTML = '<tr><td colspan="6" class="p-6 text-center text-[#617589]">Rezervasyon bulunamadı.</td></tr>';
        if (paginationInfo) paginationInfo.textContent = 'Toplam 0 kayıt';
        if (paginationButtons) paginationButtons.innerHTML = '';
        return;
    }

    // Pagination
    const totalPages = Math.ceil(reservations.length / reservationsPerPage);
    if (reservationCurrentPage > totalPages) reservationCurrentPage = 1;

    const startIndex = (reservationCurrentPage - 1) * reservationsPerPage;
    const endIndex = Math.min(startIndex + reservationsPerPage, reservations.length);
    const paginatedReservations = reservations.slice(startIndex, endIndex);

    let html = '';

    paginatedReservations.forEach(doc => {
        const fields = doc.fields || {};
        const status = getFieldValue(fields.status) || 'upcoming';
        const startDateRaw = getFieldValue(fields.startDate);
        const startDate = startDateRaw ? new Date(startDateRaw).toLocaleString('tr-TR', { day: 'numeric', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit' }) : '-';
        const endDateRaw = getFieldValue(fields.endDate);
        const endDate = endDateRaw ? new Date(endDateRaw).toLocaleString('tr-TR', { day: 'numeric', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit' }) : '-';
        const parkingName = getFieldValue(fields.parkingLotName) || '-';
        const plate = getFieldValue(fields.vehiclePlate) || '-';

        html += `
            <tr class="hover:bg-gray-50 dark:hover:bg-gray-800/50 transition-colors group">
                <td class="px-6 py-4">
                    <span class="text-sm font-bold text-[#111418] dark:text-white">${parkingName}</span>
                </td>
                <td class="px-6 py-4">
                    <span class="inline-flex items-center px-2 py-1 rounded bg-gray-100 dark:bg-gray-700 text-xs font-bold font-mono">${plate}</span>
                </td>
                <td class="px-6 py-4 text-sm text-[#111418] dark:text-gray-300">${startDate}</td>
                <td class="px-6 py-4 text-sm text-[#111418] dark:text-gray-300">${endDate}</td>
                <td class="px-6 py-4">${getStatusBadge(status)}</td>
                <td class="px-6 py-4 text-right">
                    <div class="flex items-center justify-end gap-2">
                        <button onclick="showReservationDetail('${doc.name}')" class="p-2 rounded-lg hover:bg-gray-100 dark:hover:bg-gray-700 text-gray-500 dark:text-gray-400" title="Detaylar">
                            <span class="material-symbols-outlined text-[20px]">visibility</span>
                        </button>
                        <button onclick="deleteReservation('${doc.name}')" class="p-2 rounded-lg hover:bg-red-50 dark:hover:bg-red-900/20 text-gray-500 hover:text-red-600 dark:text-gray-400 dark:hover:text-red-400" title="Sil">
                            <span class="material-symbols-outlined text-[20px]">delete</span>
                        </button>
                    </div>
                </td>
            </tr>
        `;
    });

    tableBody.innerHTML = html;

    // Pagination info
    if (paginationInfo) {
        paginationInfo.textContent = `Toplam ${reservations.length} kayıttan ${startIndex + 1}-${endIndex} arası gösteriliyor`;
    }

    // Pagination buttons
    if (paginationButtons) {
        let btnHtml = '';

        // Önceki butonu
        btnHtml += `<button onclick="goToReservationPage(${reservationCurrentPage - 1})" class="px-3 py-1.5 rounded border border-[#dbe0e6] dark:border-gray-600 text-[#617589] dark:text-gray-400 text-sm hover:bg-gray-50 dark:hover:bg-gray-700 ${reservationCurrentPage === 1 ? 'opacity-50 cursor-not-allowed' : ''}" ${reservationCurrentPage === 1 ? 'disabled' : ''}>Önceki</button>`;

        // Sayfa numaraları
        for (let i = 1; i <= Math.min(totalPages, 5); i++) {
            if (i === reservationCurrentPage) {
                btnHtml += `<button class="px-3 py-1.5 rounded bg-primary text-white text-sm font-bold shadow-sm">${i}</button>`;
            } else {
                btnHtml += `<button onclick="goToReservationPage(${i})" class="px-3 py-1.5 rounded border border-[#dbe0e6] dark:border-gray-600 text-[#617589] dark:text-gray-400 text-sm hover:bg-gray-50 dark:hover:bg-gray-700">${i}</button>`;
            }
        }

        if (totalPages > 5) {
            btnHtml += `<span class="px-2 py-1.5 text-[#617589] dark:text-gray-400">...</span>`;
            btnHtml += `<button onclick="goToReservationPage(${totalPages})" class="px-3 py-1.5 rounded border border-[#dbe0e6] dark:border-gray-600 text-[#617589] dark:text-gray-400 text-sm hover:bg-gray-50 dark:hover:bg-gray-700">${totalPages}</button>`;
        }

        // Sonraki butonu
        btnHtml += `<button onclick="goToReservationPage(${reservationCurrentPage + 1})" class="px-3 py-1.5 rounded border border-[#dbe0e6] dark:border-gray-600 text-[#617589] dark:text-gray-400 text-sm hover:bg-gray-50 dark:hover:bg-gray-700 ${reservationCurrentPage === totalPages ? 'opacity-50 cursor-not-allowed' : ''}" ${reservationCurrentPage === totalPages ? 'disabled' : ''}>Sonraki</button>`;

        paginationButtons.innerHTML = btnHtml;
    }
}

function goToReservationPage(page) {
    const totalPages = Math.ceil(allReservations.length / reservationsPerPage);
    if (page < 1 || page > totalPages) return;
    reservationCurrentPage = page;
    filterReservationsTable();
}

window.filterReservationsTable = filterReservationsTable;
window.goToReservationPage = goToReservationPage;

// Rezervasyon silme fonksiyonu
async function deleteReservation(reservationPath) {
    if (!confirm('Bu rezervasyonu kalıcı olarak silmek istediğinize emin misiniz?')) {
        return;
    }

    try {
        const headers = {};
        if (authToken) {
            headers['Authorization'] = `Bearer ${authToken}`;
        }

        const response = await fetch(`https://firestore.googleapis.com/v1/${reservationPath}`, {
            method: 'DELETE',
            headers: headers
        });

        if (response.ok) {
            alert('✅ Rezervasyon silindi!');
            loadReservations(); // Listeyi yenile
        } else {
            const errorData = await response.json();
            throw new Error(errorData.error?.message || 'Silme işlemi başarısız');
        }
    } catch (error) {
        console.error('Rezervasyon silme hatası:', error);
        alert('❌ Rezervasyon silinemedi: ' + error.message);
    }
}

// ==================== CAMPAIGNS ====================
let allCampaigns = [];

async function loadCampaigns() {
    try {
        allCampaigns = await fetchCollection('campaigns');
        const campaignsList = document.getElementById('campaignsList');

        if (!allCampaigns || allCampaigns.length === 0) {
            campaignsList.innerHTML = '<p class="text-[#617589]">Henüz kampanya eklenmemiş.</p>';
            return;
        }

        campaignsList.innerHTML = allCampaigns.map(doc => {
            const fields = doc.fields || {};
            const endDateRaw = getFieldValue(fields.endDate) || getFieldValue(fields.validUntil);
            const endDate = endDateRaw ? new Date(endDateRaw).toLocaleDateString('tr-TR') : '-';
            const discount = getFieldValue(fields.discountPercent, 'number') || getFieldValue(fields.discount, 'number') || 0;
            const title = getFieldValue(fields.title) || 'Kampanya';
            const description = getFieldValue(fields.description) || '';

            return `
                <div class="bg-white dark:bg-[#1a222b] rounded-xl border border-[#e5e7eb] dark:border-[#2f3b47] p-6 flex flex-col gap-4 hover:shadow-md transition-shadow cursor-pointer" onclick="showCampaignDetail('${doc.name}')">
                    <div class="flex items-start justify-between">
                        <div class="p-2 bg-orange-50 dark:bg-orange-900/20 rounded-lg text-orange-500">
                            <span class="material-symbols-outlined">local_offer</span>
                        </div>
                        <span class="text-xs font-bold text-primary bg-primary/10 px-2 py-1 rounded-full">%${discount} İndirim</span>
                    </div>
                    <div>
                        <h4 class="font-bold text-[#111418] dark:text-white">${title}</h4>
                        <p class="text-sm text-[#617589] mt-1 line-clamp-2">${description}</p>
                    </div>
                    <div class="flex items-center justify-between pt-2 border-t border-[#e5e7eb] dark:border-[#2f3b47]">
                        <span class="text-xs text-[#617589] flex items-center gap-1">
                            <span class="material-symbols-outlined text-[14px]">calendar_month</span>
                            Bitiş: ${endDate}
                        </span>
                        <button class="inline-flex items-center gap-1 px-3 py-1.5 rounded-lg bg-primary/10 hover:bg-primary/20 text-primary text-xs font-bold transition-colors">
                            Detay
                        </button>
                    </div>
                </div>
            `;
        }).join('');
    } catch (error) {
        console.error('Kampanyalar yüklenemedi:', error);
    }
}

function showAddCampaignModal() {
    // Focus on title input for inline form
    document.getElementById('campaignTitle')?.focus();
}

async function addCampaignInline() {
    const titleVal = document.getElementById('campaignTitle')?.value;
    if (!titleVal) {
        alert('Kampanya başlığı gerekli!');
        return;
    }

    const discountVal = parseInt(document.getElementById('campaignDiscount')?.value) || 0;
    const endDateVal = document.getElementById('campaignEndDate')?.value;
    const discountType = document.getElementById('campaignDiscountType')?.value || 'percentage';
    const category = document.getElementById('campaignCategory')?.value || 'all';
    const isFeatured = document.getElementById('campaignIsFeatured')?.checked || false;

    // Create a temporary ID for image path
    const campaignId = 'campaign_' + Date.now();

    // Loading indicator
    const saveBtn = document.querySelector('[onclick="addCampaignInline()"]');
    const originalBtnText = saveBtn?.innerHTML;
    if (saveBtn) {
        saveBtn.innerHTML = '<span class="animate-spin">⏳</span> Yükleniyor...';
        saveBtn.disabled = true;
    }

    try {
        // Upload image if selected
        let finalImageURL = document.getElementById('campaignImageURL')?.value || '';
        const imageFile = document.getElementById('campaignImageFile')?.files[0];

        if (imageFile) {
            finalImageURL = await uploadCampaignImage(campaignId, imageFile);
        }

        const campaign = {
            fields: {
                title: { stringValue: titleVal },
                description: { stringValue: document.getElementById('campaignDesc')?.value || '' },
                // iOS ve Admin Panel uyumlu alan adları
                discountPercent: { integerValue: String(discountVal) },
                discount: { integerValue: String(discountVal) }, // Geriye dönük uyumluluk
                discountType: { stringValue: discountType },
                category: { stringValue: category },
                isFeatured: { booleanValue: isFeatured },
                validUntil: { timestampValue: new Date(endDateVal || Date.now()).toISOString() },
                startDate: { timestampValue: new Date(document.getElementById('campaignStartDate')?.value || Date.now()).toISOString() },
                endDate: { timestampValue: new Date(endDateVal || Date.now()).toISOString() },
                active: { booleanValue: true },
                isActive: { booleanValue: true }, // iOS uses isActive
                createdAt: { timestampValue: new Date().toISOString() },
                imageURL: { stringValue: finalImageURL }
            }
        };

        const url = `https://firestore.googleapis.com/v1/projects/${firebaseConfig.projectId}/databases/(default)/documents/campaigns`;

        const headers = { 'Content-Type': 'application/json' };
        if (authToken) {
            headers['Authorization'] = `Bearer ${authToken}`;
        }

        const response = await fetch(url, {
            method: 'POST',
            headers: headers,
            body: JSON.stringify(campaign)
        });

        if (response.ok) {
            alert('✅ Kampanya başarıyla eklendi!');
            clearCampaignForm();
            loadCampaigns();
            loadDashboardStats();
        } else {
            const data = await response.json();
            throw new Error(data.error?.message || 'Kayıt başarısız');
        }
    } catch (error) {
        alert('❌ Hata: ' + error.message);
    } finally {
        if (saveBtn) {
            saveBtn.innerHTML = originalBtnText || 'Kampanyayı Kaydet';
            saveBtn.disabled = false;
        }
    }
}

async function uploadCampaignImage(campaignId, file) {
    const storageBucket = 'otoparkin.appspot.com';
    const fileName = `campaigns/${campaignId}_${Date.now()}.jpg`;

    try {
        // Convert to blob
        const blob = file; // It's already a File/Blob

        // Firebase Storage upload URL
        const uploadUrl = `https://firebasestorage.googleapis.com/v0/b/${storageBucket}/o?name=${encodeURIComponent(fileName)}`;

        const response = await fetch(uploadUrl, {
            method: 'POST',
            headers: {
                'Content-Type': file.type || 'image/jpeg'
            },
            body: blob
        });

        if (response.ok) {
            const data = await response.json();
            // Create public URL
            const publicUrl = `https://firebasestorage.googleapis.com/v0/b/${storageBucket}/o/${encodeURIComponent(data.name)}?alt=media`;
            console.log(`✅ Kampanya resmi yüklendi: ${publicUrl}`);
            return publicUrl;
        } else {
            console.error('Kampanya resmi yüklenemedi:', await response.text());
            return '';
        }
    } catch (error) {
        console.error('Kampanya resmi yükleme hatası:', error);
        return '';
    }
}

function clearCampaignForm() {
    document.getElementById('campaignTitle').value = '';
    document.getElementById('campaignDesc').value = '';
    document.getElementById('campaignDiscount').value = '';
    document.getElementById('campaignStartDate').value = '';
    document.getElementById('campaignEndDate').value = '';
    document.getElementById('campaignImageURL').value = '';
    document.getElementById('campaignCategory').value = 'all';
    document.getElementById('campaignIsFeatured').checked = false;
    removeCampaignImage();
}

function removeCampaignImage() {
    document.getElementById('campaignPreviewImg').src = '';
    document.getElementById('campaignImagePreview').classList.add('hidden');
    document.getElementById('campaignImageFile').value = '';

    // Uygulama önizlemesini de sıfırla
    const iosImg = document.getElementById('iosPreviewImg');
    if (iosImg) {
        iosImg.src = '';
        iosImg.classList.add('hidden');
    }
}

// Mobil Uygulama Önizleme Güncelleme
function updateCampaignPreview() {
    const title = document.getElementById('campaignTitle')?.value || 'İndirim Başlığı';
    const desc = document.getElementById('campaignDesc')?.value || 'Kampanya detay açıklaması burada görünecek.';
    const discount = document.getElementById('campaignDiscount')?.value || '0';
    const discountType = document.getElementById('campaignDiscountType')?.value;
    const category = document.getElementById('campaignCategory')?.value || 'all';

    // Başlık ve Açıklama
    if (document.getElementById('iosPreviewTitle')) document.getElementById('iosPreviewTitle').textContent = title;
    if (document.getElementById('iosPreviewDesc')) document.getElementById('iosPreviewDesc').textContent = desc;

    // İndirim Metni
    const discountEl = document.getElementById('iosPreviewDiscount');
    if (discountEl) {
        if (discountType === 'percentage') {
            discountEl.textContent = `%${discount} İNDİRİM`;
        } else {
            discountEl.textContent = `${discount}₺ İNDİRİM`;
        }
    }

    // Kategori
    const catEl = document.getElementById('iosPreviewCategory');
    if (catEl) {
        const catLabels = { all: 'GENEL', avm: 'AVM', airport: 'HAVALİMANI', street: 'CADDE', valet: 'VALE' };
        catEl.textContent = catLabels[category] || 'GENEL';
    }

    // Görsel (URL ile manuel giriş)
    const manualImageUrl = document.getElementById('campaignImageURL')?.value;
    const iosImg = document.getElementById('iosPreviewImg');
    if (manualImageUrl && iosImg) {
        iosImg.src = manualImageUrl;
        iosImg.classList.remove('hidden');
    }
}

// Inputlara event listener ekle
document.addEventListener('DOMContentLoaded', () => {
    const inputs = ['campaignTitle', 'campaignDesc', 'campaignDiscount', 'campaignDiscountType', 'campaignCategory', 'campaignImageURL'];
    inputs.forEach(id => {
        const el = document.getElementById(id);
        if (el) {
            el.addEventListener('input', updateCampaignPreview);
            el.addEventListener('change', updateCampaignPreview);
        }
    });
});

function previewCampaignImage(input) {
    if (input.files && input.files[0]) {
        const reader = new FileReader();
        reader.onload = function (e) {
            document.getElementById('campaignPreviewImg').src = e.target.result;
            document.getElementById('campaignImagePreview').classList.remove('hidden');

            // Uygulama önizlemesini de güncelle
            const iosImg = document.getElementById('iosPreviewImg');
            if (iosImg) {
                iosImg.src = e.target.result;
                iosImg.classList.remove('hidden');
            }
        };
        reader.readAsDataURL(input.files[0]);
    }
}

async function addCampaign() {
    // Legacy - calls inline version
    await addCampaignInline();
}

async function deleteCampaign(idOrPath) {
    if (!confirm('Bu kampanyayı silmek istediğinize emin misiniz?')) return;

    // Extract ID if full path is provided
    const id = idOrPath.includes('/') ? idOrPath.split('/').pop() : idOrPath;
    const url = `https://firestore.googleapis.com/v1/projects/${firebaseConfig.projectId}/databases/(default)/documents/campaigns/${id}`;

    try {
        const headers = {};
        if (authToken) {
            headers['Authorization'] = `Bearer ${authToken}`;
        }

        const response = await fetch(url, {
            method: 'DELETE',
            headers: headers
        });

        if (response.ok) {
            alert('✅ Kampanya başarıyla silindi!');
            loadCampaigns();
            loadDashboardStats();
        } else {
            const data = await response.json();
            throw new Error(data.error?.message || 'Silme işlemi başarısız');
        }
    } catch (error) {
        console.error('Silme hatası:', error);
        alert('❌ Hata: ' + error.message);
    }
}

let currentCampaignDocPath = null;

function showCampaignDetail(docPath) {
    currentCampaignDocPath = docPath;

    // Find campaign in allCampaigns array
    const campaignDoc = allCampaigns.find(doc => doc.name === docPath);
    if (!campaignDoc) {
        alert('Kampanya bulunamadı!');
        return;
    }

    const fields = campaignDoc.fields;
    const title = fields.title?.stringValue || 'Kampanya';
    const description = fields.description?.stringValue || 'Açıklama bulunmuyor.';
    const discount = fields.discountPercent?.integerValue || 0;
    const startDate = fields.startDate?.timestampValue
        ? new Date(fields.startDate.timestampValue).toLocaleDateString('tr-TR', { day: 'numeric', month: 'short', year: 'numeric' })
        : '-';
    const endDate = fields.endDate?.timestampValue
        ? new Date(fields.endDate.timestampValue).toLocaleDateString('tr-TR', { day: 'numeric', month: 'short', year: 'numeric' })
        : '-';
    const isActive = fields.active?.booleanValue !== false;

    // Populate panel
    document.getElementById('campaignDetailTitle').textContent = title;
    document.getElementById('campaignDetailCode').textContent = fields.code?.stringValue || 'Kod yok';
    document.getElementById('campaignDetailDesc').textContent = `"${description}"`;
    document.getElementById('campaignDetailStartDate').textContent = startDate;
    document.getElementById('campaignDetailEndDate').textContent = endDate;
    document.getElementById('campaignDetailParkings').textContent = 'Tüm Şubeler';

    // Status badge
    const statusBadgeEl = document.getElementById('campaignDetailStatusBadge');
    if (isActive) {
        statusBadgeEl.className = 'px-2.5 py-1 rounded-full bg-green-50 dark:bg-green-900/20 text-green-600 dark:text-green-400 text-xs font-bold border border-green-100 dark:border-green-800/30';
        statusBadgeEl.textContent = 'Aktif';
    } else {
        statusBadgeEl.className = 'px-2.5 py-1 rounded-full bg-gray-100 dark:bg-gray-700 text-gray-600 dark:text-gray-300 text-xs font-bold';
        statusBadgeEl.textContent = 'Pasif';
    }

    // Discount badge
    const discountBadgeEl = document.getElementById('campaignDetailDiscountBadge');
    discountBadgeEl.className = 'px-2.5 py-1 rounded-full bg-blue-50 dark:bg-blue-900/20 text-blue-600 dark:text-blue-300 text-xs font-bold border border-blue-100 dark:border-blue-800/30';
    discountBadgeEl.textContent = `%${discount} İndirim`;

    // Set up delete button
    const docId = docPath.split('/').pop();
    document.getElementById('campaignDetailDeleteBtn').onclick = () => deleteCampaign(docId);

    // Show panel
    document.getElementById('campaignDetailPanel').style.display = 'flex';
}

function closeCampaignDetail() {
    document.getElementById('campaignDetailPanel').style.display = 'none';
    currentCampaignDocPath = null;
}

// ==================== NOTIFICATIONS ====================
let allNotifications = [];

async function loadNotifications() {
    try {
        allNotifications = await fetchCollection('notifications');

        renderNotifications(allNotifications);
        updateNotificationStats();
    } catch (error) {
        console.error('Bildirimler yüklenemedi:', error);
    }
}

function renderNotifications(notifications) {
    const notificationsList = document.getElementById('notificationsList');

    if (!notifications || notifications.length === 0) {
        notificationsList.innerHTML = '<tr><td colspan="5" class="py-6 px-6 text-center text-[#617589]">Henüz bildirim gönderilmemiş.</td></tr>';
        return;
    }

    let html = '';

    notifications.forEach(doc => {
        const fields = doc.fields || {};
        const id = doc.name.split('/').pop();
        const title = getFieldValue(fields.title) || '-';
        const body = getFieldValue(fields.message) || getFieldValue(fields.body) || '';
        const audience = getFieldValue(fields.audience) || 'all';
        const status = getFieldValue(fields.status) || 'sent';
        const timestampValue = getFieldValue(fields.date) || getFieldValue(fields.timestamp);
        const createdAt = timestampValue
            ? new Date(timestampValue).toLocaleString('tr-TR', { day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' })
            : '-';

        const audienceLabels = { all: 'Tümü', vip: 'VIP', debt: 'Borçlu' };
        const audienceLabel = audienceLabels[audience] || 'Tümü';

        let statusBadge = '';
        if (status === 'sent') {
            statusBadge = '<span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-green-100 dark:bg-green-900/40 text-green-800 dark:text-green-300">Gönderildi</span>';
        } else if (status === 'pending') {
            statusBadge = '<span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-yellow-100 dark:bg-yellow-900/40 text-yellow-800 dark:text-yellow-300">Bekliyor</span>';
        } else {
            statusBadge = '<span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-gray-100 dark:bg-gray-700 text-gray-800 dark:text-gray-300">Taslak</span>';
        }

        html += `
            <tr class="hover:bg-gray-50 dark:hover:bg-gray-800/50 transition-colors group cursor-pointer" onclick="showNotificationDetail('${doc.name}')">
                <td class="py-4 px-6">
                    <div class="flex flex-col">
                        <span class="text-sm font-bold text-[#111418] dark:text-white">${title}</span>
                        <span class="text-xs text-[#617589] truncate max-w-[200px]">${body}</span>
                    </div>
                </td>
                <td class="py-4 px-6">
                    <span class="text-sm text-[#111418] dark:text-gray-300">${audienceLabel}</span>
                </td>
                <td class="py-4 px-6">
                    <span class="text-sm text-[#111418] dark:text-gray-300">${createdAt}</span>
                </td>
                <td class="py-4 px-6">${statusBadge}</td>
                <td class="py-4 px-6 text-end">
                    <div class="flex items-center justify-end gap-2">
                        <button onclick="event.stopPropagation(); showNotificationDetail('${doc.name}')" class="inline-flex items-center gap-1 px-3 py-1.5 rounded-lg bg-primary/10 hover:bg-primary/20 text-primary text-xs font-bold transition-colors">
                            <span class="material-symbols-outlined text-sm">visibility</span>
                            Detay
                        </button>
                        <button onclick="event.stopPropagation(); deleteNotificationDirect('${id}')" class="inline-flex items-center gap-1 px-3 py-1.5 rounded-lg bg-red-50 hover:bg-red-100 dark:bg-red-900/20 dark:hover:bg-red-900/30 text-red-600 text-xs font-bold transition-colors">
                            <span class="material-symbols-outlined text-sm">delete</span>
                            Sil
                        </button>
                    </div>
                </td>
            </tr>
        `;
    });

    notificationsList.innerHTML = html;
}

// Bildirim silme fonksiyonu (direkt listeden)
async function deleteNotificationDirect(notificationId) {
    if (!confirm('Bu bildirimi silmek istediğinize emin misiniz?')) {
        return;
    }

    const url = `https://firestore.googleapis.com/v1/projects/${firebaseConfig.projectId}/databases/(default)/documents/notifications/${notificationId}`;

    try {
        const headers = {};
        if (authToken) {
            headers['Authorization'] = `Bearer ${authToken}`;
        }

        const response = await fetch(url, {
            method: 'DELETE',
            headers: headers
        });

        if (response.ok) {
            alert('✅ Bildirim silindi!');
            loadNotifications();
        } else {
            throw new Error('Silme işlemi başarısız');
        }
    } catch (error) {
        alert('❌ Hata: ' + error.message);
    }
}

window.deleteNotificationDirect = deleteNotificationDirect;

function updateNotificationStats() {
    let sent = 0, pending = 0, scheduled = 0;

    allNotifications.forEach(doc => {
        const status = doc.fields?.status?.stringValue || 'sent';
        if (status === 'sent') sent++;
        else if (status === 'pending') pending++;
        else if (status === 'scheduled') scheduled++;
    });

    document.getElementById('notifStatsSent').textContent = sent;
    document.getElementById('notifStatsPending').textContent = pending;
    document.getElementById('notifStatsScheduled').textContent = scheduled;
}

function filterNotifications() {
    const searchTerm = document.getElementById('notifSearchInput')?.value.toLowerCase() || '';

    const filtered = allNotifications.filter(doc => {
        const title = (doc.fields?.title?.stringValue || '').toLowerCase();
        const body = (doc.fields?.body?.stringValue || '').toLowerCase();
        return title.includes(searchTerm) || body.includes(searchTerm);
    });

    renderNotifications(filtered);
}

function showAddNotificationModal() {
    document.getElementById('notifTitle')?.focus();
}

async function sendNotificationInline() {
    const titleVal = document.getElementById('notifTitle')?.value;
    if (!titleVal) {
        alert('Bildirim başlığı gerekli!');
        return;
    }

    const bodyVal = document.getElementById('notifContent')?.value || '';
    const audienceVal = document.getElementById('notifAudience')?.value || 'all';

    try {
        // 1. Save notification to Firestore FIRST (Panel geçmişi için)
        const notification = {
            fields: {
                title: { stringValue: titleVal },
                message: { stringValue: bodyVal },
                audience: { stringValue: audienceVal },
                status: { stringValue: 'sent' },
                type: { stringValue: 'announcement' },
                priority: { stringValue: 'normal' },
                date: { timestampValue: new Date().toISOString() }
            }
        };

        const firestoreUrl = `https://firestore.googleapis.com/v1/projects/${firebaseConfig.projectId}/databases/(default)/documents/notifications`;
        const firestoreResponse = await fetch(firestoreUrl, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
                'Authorization': authToken ? `Bearer ${authToken}` : ''
            },
            body: JSON.stringify(notification)
        });

        if (!firestoreResponse.ok) {
            console.warn('⚠️ Firestore kayıt hatası (geçmişe eklenemedi)');
        }

        // 2. Send push notification via Firebase Cloud Function (Mutlak URL)
        // cloudFunctionUrl zaten tepede https://us-central1... olarak ayarlı
        const pushResponse = await fetch(cloudFunctionUrl, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
                'Authorization': authToken ? `Bearer ${authToken}` : ''
            },
            body: JSON.stringify({
                title: titleVal,
                body: bodyVal,
                message: bodyVal,
                targetType: audienceVal === 'all' ? 'all' : 'user'
            })
        });

        const pushResult = await pushResponse.json().catch(() => ({}));
        console.log('Push notification result:', pushResult);

        alert('✅ Bildirim kaydedildi ve push sırasına alındı!');
        clearNotificationForm();
        loadNotifications();
        loadDashboardStats();
    } catch (error) {
        console.error('Bildirim hatası:', error);
        alert('❌ Hata oluştu: ' + error.message);
    }
}

function clearNotificationForm() {
    document.getElementById('notifTitle').value = '';
    document.getElementById('notifContent').value = '';
    document.getElementById('notifAudience').value = 'all';
    document.getElementById('notifSchedule').value = '';
}

async function sendNotification() {
    // Legacy - calls inline version
    await sendNotificationInline();
}

async function deleteNotification(id) {
    if (!confirm('Bu bildirimi silmek istediğinize emin misiniz?')) return;

    const url = `https://firestore.googleapis.com/v1/projects/${firebaseConfig.projectId}/databases/(default)/documents/notifications/${id}`;

    try {
        const headers = {};
        if (authToken) {
            headers['Authorization'] = `Bearer ${authToken}`;
        }
        await fetch(url, { method: 'DELETE', headers: headers });
        alert('✅ Bildirim silindi!');
        closeNotificationDetail();
        loadNotifications();
    } catch (error) {
        alert('❌ Hata: ' + error.message);
    }
}

let currentNotificationDocPath = null;

function showNotificationDetail(docPath) {
    currentNotificationDocPath = docPath;

    const notifDoc = allNotifications.find(doc => doc.name === docPath);
    if (!notifDoc) {
        alert('Bildirim bulunamadı!');
        return;
    }

    const fields = notifDoc.fields;
    const title = fields.title?.stringValue || 'Bildirim';
    const body = fields.message?.stringValue || fields.body?.stringValue || 'İçerik bulunmuyor.';
    const audience = fields.audience?.stringValue || 'all';
    const status = fields.status?.stringValue || 'sent';
    const timestampValue = fields.date?.timestampValue || fields.timestamp?.timestampValue;
    const timestamp = timestampValue
        ? new Date(timestampValue).toLocaleString('tr-TR', { day: 'numeric', month: 'long', year: 'numeric', hour: '2-digit', minute: '2-digit' })
        : '-';

    const audienceLabels = { all: 'Tüm Kullanıcılar', vip: 'VIP Üyeler', debt: 'Borçlu Kullanıcılar' };

    // Populate panel
    document.getElementById('notifDetailTitle').textContent = title;
    document.getElementById('notifDetailContent').textContent = body;
    document.getElementById('notifDetailDate').textContent = timestamp;
    document.getElementById('notifDetailAudience').textContent = audienceLabels[audience] || 'Tüm Kullanıcılar';
    document.getElementById('notifDetailAudienceBadge').textContent = audienceLabels[audience] || 'Tüm Kullanıcılar';

    // Status badge
    const statusBadgeEl = document.getElementById('notifDetailStatusBadge');
    if (status === 'sent') {
        statusBadgeEl.className = 'px-2.5 py-1 rounded-full bg-green-50 dark:bg-green-900/20 text-green-600 dark:text-green-400 text-xs font-bold border border-green-100 dark:border-green-800/30';
        statusBadgeEl.textContent = 'Gönderildi';
    } else if (status === 'scheduled') {
        statusBadgeEl.className = 'px-2.5 py-1 rounded-full bg-blue-50 dark:bg-blue-900/20 text-blue-600 dark:text-blue-300 text-xs font-bold border border-blue-100 dark:border-blue-800/30';
        statusBadgeEl.textContent = 'Planlandı';
    } else {
        statusBadgeEl.className = 'px-2.5 py-1 rounded-full bg-yellow-50 dark:bg-yellow-900/20 text-yellow-600 dark:text-yellow-300 text-xs font-bold border border-yellow-100 dark:border-yellow-800/30';
        statusBadgeEl.textContent = 'Bekliyor';
    }

    // Set up delete button
    const docId = docPath.split('/').pop();
    document.getElementById('notifDetailDeleteBtn').onclick = () => deleteNotification(docId);

    // Show panel
    document.getElementById('notificationDetailPanel').style.display = 'flex';
}

function closeNotificationDetail() {
    document.getElementById('notificationDetailPanel').style.display = 'none';
    currentNotificationDocPath = null;
}

async function resendNotification() {
    if (!currentNotificationDocPath) return;

    const notifDoc = allNotifications.find(doc => doc.name === currentNotificationDocPath);
    if (!notifDoc) return;

    const fields = notifDoc.fields;
    const notification = {
        fields: {
            title: { stringValue: fields.title?.stringValue || '' },
            body: { stringValue: fields.body?.stringValue || '' },
            audience: { stringValue: fields.audience?.stringValue || 'all' },
            status: { stringValue: 'sent' },
            timestamp: { timestampValue: new Date().toISOString() }
        }
    };

    const url = `https://firestore.googleapis.com/v1/projects/${firebaseConfig.projectId}/databases/(default)/documents/notifications`;

    try {
        const resendHeaders = { 'Content-Type': 'application/json' };
        if (authToken) {
            resendHeaders['Authorization'] = `Bearer ${authToken}`;
        }

        const response = await fetch(url, {
            method: 'POST',
            headers: resendHeaders,
            body: JSON.stringify(notification)
        });

        if (response.ok) {
            alert('✅ Bildirim tekrar gönderildi!');
            closeNotificationDetail();
            loadNotifications();
        }
    } catch (error) {
        alert('❌ Hata: ' + error.message);
    }
}

// ==================== FINANCE ====================
let allFinanceTransactions = [];
let allFinanceUsers = {};

async function loadFinance() {
    try {
        // Load reservations for transactions using fetchCollection
        const [reservationsDocs, usersDocs] = await Promise.all([
            fetchCollection('reservations'),
            fetchCollection('users')
        ]);

        // Create user lookup map
        allFinanceUsers = {};
        if (usersDocs) {
            usersDocs.forEach(doc => {
                const id = doc.name.split('/').pop();
                const fields = doc.fields || {};
                const firstName = getFieldValue(fields.firstName);
                const lastName = getFieldValue(fields.lastName);
                allFinanceUsers[id] = {
                    name: `${firstName} ${lastName}`.trim() || 'İsimsiz',
                    email: getFieldValue(fields.email) || ''
                };
            });
        }

        allFinanceTransactions = reservationsDocs || [];

        // Calculate stats
        let totalRevenue = 0;
        allFinanceTransactions.forEach(doc => {
            const fields = doc.fields || {};
            totalRevenue += parseFloat(getFieldValue(fields.totalPrice, 'number') || 0);
        });

        const avgPayment = allFinanceTransactions.length > 0 ? totalRevenue / allFinanceTransactions.length : 0;

        document.getElementById('financeDailyRevenue').textContent = `₺${totalRevenue.toLocaleString('tr-TR')}`;
        document.getElementById('financeTotalTransactions').textContent = allFinanceTransactions.length;
        document.getElementById('financeActiveUsers').textContent = Object.keys(allFinanceUsers).length;
        document.getElementById('financeAvgPayment').textContent = `₺${avgPayment.toFixed(2)}`;

        renderFinanceTransactions(allFinanceTransactions);
    } catch (error) {
        console.error('Finans verileri yüklenemedi:', error);
    }
}

function renderFinanceTransactions(transactions) {
    const tbody = document.getElementById('financeTransactionsList');

    if (!transactions || transactions.length === 0) {
        tbody.innerHTML = '<tr><td colspan="7" class="px-6 py-6 text-center text-[#617589]">Henüz işlem bulunmuyor.</td></tr>';
        return;
    }

    let html = '';
    transactions.forEach(doc => {
        const fields = doc.fields;
        const userId = fields.userId?.stringValue || '';
        const user = allFinanceUsers[userId] || { name: 'Bilinmiyor', email: '' };
        const plate = fields.plateNumber?.stringValue || fields.licensePlate?.stringValue || '-';
        const duration = fields.duration?.stringValue || `${fields.hours?.integerValue || 1} Saat`;
        const amount = parseFloat(fields.totalPrice?.doubleValue || fields.totalPrice?.integerValue || 0);
        const status = fields.status?.stringValue || 'completed';
        const createdAt = fields.createdAt?.timestampValue
            ? new Date(fields.createdAt.timestampValue).toLocaleString('tr-TR', { day: '2-digit', month: '2-digit', year: 'numeric', hour: '2-digit', minute: '2-digit' })
            : '-';

        const initials = user.name.split(' ').map(n => n[0]).join('').slice(0, 2).toUpperCase();
        const colors = ['bg-primary/10 text-primary', 'bg-purple-100 text-purple-600', 'bg-orange-100 text-orange-600', 'bg-blue-100 text-blue-600', 'bg-green-100 text-green-600'];
        const colorClass = colors[Math.abs(user.name.charCodeAt(0)) % colors.length];

        let statusBadge = '';
        if (status === 'completed' || status === 'success') {
            statusBadge = '<span class="inline-flex items-center gap-1 rounded-full bg-green-50 dark:bg-green-900/30 px-2 py-1 text-xs font-semibold text-green-700 dark:text-green-300"><span class="size-1.5 rounded-full bg-green-600"></span>Başarılı</span>';
        } else if (status === 'pending' || status === 'active') {
            statusBadge = '<span class="inline-flex items-center gap-1 rounded-full bg-yellow-50 dark:bg-yellow-900/30 px-2 py-1 text-xs font-semibold text-yellow-700 dark:text-yellow-300"><span class="size-1.5 rounded-full bg-yellow-600"></span>Bekliyor</span>';
        } else {
            statusBadge = '<span class="inline-flex items-center gap-1 rounded-full bg-red-50 dark:bg-red-900/30 px-2 py-1 text-xs font-semibold text-red-700 dark:text-red-300"><span class="size-1.5 rounded-full bg-red-600"></span>İptal</span>';
        }

        html += `
            <tr class="hover:bg-gray-50 dark:hover:bg-gray-800/50 transition-colors group">
                <td class="px-6 py-4 whitespace-nowrap text-sm text-[#617589]">
                    <div class="flex items-center gap-2">
                        <span class="material-symbols-outlined text-[#617589] text-[16px]">schedule</span>
                        ${createdAt}
                    </div>
                </td>
                <td class="px-6 py-4 whitespace-nowrap">
                    <a onclick="showFinanceUserDetail('${userId}')" class="text-primary font-bold hover:underline cursor-pointer flex items-center gap-2">
                        <div class="size-6 rounded-full ${colorClass} flex items-center justify-center text-xs font-bold">${initials}</div>
                        ${user.name}
                    </a>
                </td>
                <td class="px-6 py-4 whitespace-nowrap">
                    <span class="text-sm text-[#111418] dark:text-white font-medium font-mono bg-gray-50 dark:bg-gray-800 rounded px-2 py-0.5">${plate}</span>
                </td>
                <td class="px-6 py-4 whitespace-nowrap text-sm text-[#617589]">${duration}</td>
                <td class="px-6 py-4 whitespace-nowrap text-sm text-[#111418] dark:text-white font-bold text-right">₺${amount.toFixed(2)}</td>
                <td class="px-6 py-4 whitespace-nowrap text-center">${statusBadge}</td>
                <td class="px-6 py-4 whitespace-nowrap text-center">
                    <button onclick="showFinanceUserDetail('${userId}')" class="p-1.5 hover:bg-gray-100 dark:hover:bg-gray-700 rounded-md text-[#617589] transition-colors" title="Detayları Görüntüle">
                        <span class="material-symbols-outlined text-[20px]">visibility</span>
                    </button>
                </td>
            </tr>
        `;
    });

    tbody.innerHTML = html;
}

function filterFinanceTransactions() {
    const searchTerm = document.getElementById('financeSearchInput')?.value.toLowerCase() || '';
    const statusFilter = document.getElementById('financeStatusFilter')?.value || '';

    const filtered = allFinanceTransactions.filter(doc => {
        const fields = doc.fields;
        const userId = fields.userId?.stringValue || '';
        const user = allFinanceUsers[userId] || { name: '', email: '' };
        const plate = (fields.plateNumber?.stringValue || fields.licensePlate?.stringValue || '').toLowerCase();
        const status = fields.status?.stringValue || 'completed';

        const matchesSearch = user.name.toLowerCase().includes(searchTerm) ||
            user.email.toLowerCase().includes(searchTerm) ||
            plate.includes(searchTerm);

        const matchesStatus = !statusFilter ||
            (statusFilter === 'success' && (status === 'completed' || status === 'success')) ||
            (statusFilter === 'pending' && (status === 'pending' || status === 'active')) ||
            (statusFilter === 'failed' && (status === 'cancelled' || status === 'failed'));

        return matchesSearch && matchesStatus;
    });

    renderFinanceTransactions(filtered);
}

let currentFinanceUserId = null;

async function showFinanceUserDetail(userId) {
    currentFinanceUserId = userId;

    const user = allFinanceUsers[userId];
    if (!user) {
        alert('Kullanıcı bulunamadı!');
        return;
    }

    // Filter transactions for this user
    const userTransactions = allFinanceTransactions.filter(doc =>
        doc.fields?.userId?.stringValue === userId
    );

    // Calculate stats
    let totalSpent = 0;
    let totalHours = 0;

    userTransactions.forEach(doc => {
        totalSpent += parseFloat(doc.fields?.totalPrice?.doubleValue || doc.fields?.totalPrice?.integerValue || 0);
        totalHours += parseInt(doc.fields?.hours?.integerValue || 1);
    });

    const avgDuration = userTransactions.length > 0 ? (totalHours / userTransactions.length).toFixed(1) : 0;

    // Get user's plate from first transaction
    const firstTx = userTransactions[0];
    const plate = firstTx?.fields?.plateNumber?.stringValue || firstTx?.fields?.licensePlate?.stringValue || '-';

    // Populate panel
    const initials = user.name.split(' ').map(n => n[0]).join('').slice(0, 2).toUpperCase();
    document.getElementById('financeUserAvatar').textContent = initials;
    document.getElementById('financeUserName').textContent = user.name;
    document.getElementById('financeUserMeta').textContent = `Üye ID: #${userId.slice(-5).toUpperCase()}`;
    document.getElementById('financeUserEmail').textContent = user.email || '-';
    document.getElementById('financeUserPlate').textContent = plate;
    document.getElementById('financeUserTotalSpent').textContent = `₺${totalSpent.toLocaleString('tr-TR')}`;
    document.getElementById('financeUserTotalParkings').textContent = `${userTransactions.length} Kez`;
    document.getElementById('financeUserAvgDuration').textContent = `${avgDuration} Saat`;

    // Render payment history
    const tbody = document.getElementById('financeUserPaymentHistory');
    let html = '';

    if (userTransactions.length === 0) {
        html = '<tr><td colspan="6" class="px-6 py-6 text-center text-[#617589]">Ödeme geçmişi bulunamadı.</td></tr>';
    } else {
        userTransactions.forEach(doc => {
            const fields = doc.fields;
            const parkingName = fields.parkingName?.stringValue || fields.parkingId?.stringValue || 'Otopark';
            const plate = fields.plateNumber?.stringValue || fields.licensePlate?.stringValue || '-';
            const duration = fields.duration?.stringValue || `${fields.hours?.integerValue || 1} Saat`;
            const amount = parseFloat(fields.totalPrice?.doubleValue || fields.totalPrice?.integerValue || 0);
            const status = fields.status?.stringValue || 'completed';
            const createdAt = fields.createdAt?.timestampValue
                ? new Date(fields.createdAt.timestampValue).toLocaleString('tr-TR', { day: '2-digit', month: '2-digit', year: 'numeric', hour: '2-digit', minute: '2-digit' })
                : '-';

            let statusBadge = '';
            if (status === 'completed' || status === 'success') {
                statusBadge = '<span class="inline-flex items-center gap-1 rounded-full bg-green-50 dark:bg-green-900/30 px-2 py-0.5 text-xs font-semibold text-green-700 dark:text-green-300"><span class="size-1.5 rounded-full bg-green-600"></span>Başarılı</span>';
            } else if (status === 'pending' || status === 'active') {
                statusBadge = '<span class="inline-flex items-center gap-1 rounded-full bg-yellow-50 dark:bg-yellow-900/30 px-2 py-0.5 text-xs font-semibold text-yellow-700 dark:text-yellow-300"><span class="size-1.5 rounded-full bg-yellow-600"></span>Bekliyor</span>';
            } else {
                statusBadge = '<span class="inline-flex items-center gap-1 rounded-full bg-red-50 dark:bg-red-900/30 px-2 py-0.5 text-xs font-semibold text-red-700 dark:text-red-300"><span class="size-1.5 rounded-full bg-red-600"></span>İptal</span>';
            }

            html += `
                <tr class="hover:bg-gray-50 dark:hover:bg-gray-800/50 transition-colors">
                    <td class="px-6 py-4 whitespace-nowrap text-sm text-[#617589]">
                        <div class="flex items-center gap-2">
                            <span class="material-symbols-outlined text-[#617589] text-[16px]">schedule</span>
                            ${createdAt}
                        </div>
                    </td>
                    <td class="px-6 py-4 whitespace-nowrap text-sm text-[#111418] dark:text-white font-semibold">${parkingName}</td>
                    <td class="px-6 py-4 whitespace-nowrap">
                        <span class="text-sm text-[#111418] dark:text-white font-medium font-mono bg-gray-50 dark:bg-gray-800 rounded px-2 py-0.5">${plate}</span>
                    </td>
                    <td class="px-6 py-4 whitespace-nowrap text-sm text-[#617589]">${duration}</td>
                    <td class="px-6 py-4 whitespace-nowrap text-sm text-[#111418] dark:text-white font-bold text-right">₺${amount.toFixed(2)}</td>
                    <td class="px-6 py-4 whitespace-nowrap text-center">${statusBadge}</td>
                </tr>
            `;
        });
    }

    tbody.innerHTML = html;

    // Hide all sections and show financeUserDetailSection
    document.querySelectorAll('.section').forEach(s => s.style.display = 'none');
    document.getElementById('financeUserDetailSection').style.display = 'flex';
}

function closeFinanceUserDetail() {
    document.getElementById('financeUserDetailSection').style.display = 'none';
    document.getElementById('financeSection').style.display = 'flex';
    currentFinanceUserId = null;
}

function exportUserPayments() {
    if (!currentFinanceUserId) return;

    const user = allFinanceUsers[currentFinanceUserId];
    const userTransactions = allFinanceTransactions.filter(doc =>
        doc.fields?.userId?.stringValue === currentFinanceUserId
    );

    let csvContent = 'Tarih,Otopark,Tutar,Durum\n';
    userTransactions.forEach(doc => {
        const fields = doc.fields;
        const parkingName = fields.parkingName?.stringValue || 'Otopark';
        const amount = parseFloat(fields.totalPrice?.doubleValue || fields.totalPrice?.integerValue || 0);
        const status = fields.status?.stringValue || 'completed';
        const createdAt = fields.createdAt?.timestampValue
            ? new Date(fields.createdAt.timestampValue).toLocaleDateString('tr-TR')
            : '-';
        csvContent += `${createdAt},${parkingName},₺${amount.toFixed(2)},${status}\n`;
    });

    const blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' });
    const link = document.createElement('a');
    link.href = URL.createObjectURL(blob);
    link.download = `${user?.name || 'kullanici'}_odeme_gecmisi.csv`;
    link.click();
}

// ==================== MODALS ====================
function closeModal(modalId) {
    document.getElementById(modalId).style.display = 'none';
}

// Close modals on outside click
document.addEventListener('click', function (e) {
    if (e.target.classList.contains('fixed')) {
        e.target.style.display = 'none';
    }
});

// ==================== GLOBAL EXPORTS ====================
window.login = login;
window.logout = logout;
window.showSection = showSection;
window.showAddParkingModal = showAddParkingModal;
window.addParking = addParking;
window.deleteParking = deleteParking;
window.filterParkings = filterParkings;
window.addParkingInline = addParkingInline;
window.clearParkingForm = clearParkingForm;
window.showAddCampaignModal = showAddCampaignModal;
window.addCampaign = addCampaign;
window.addCampaignInline = addCampaignInline;
window.clearCampaignForm = clearCampaignForm;
window.previewCampaignImage = previewCampaignImage;
window.removeCampaignImage = removeCampaignImage;
window.deleteCampaign = deleteCampaign;
window.showCampaignDetail = showCampaignDetail;
window.closeCampaignDetail = closeCampaignDetail;
window.showAddNotificationModal = showAddNotificationModal;
window.sendNotification = sendNotification;
window.closeModal = closeModal;
window.filterUsers = filterUsers;
window.deleteUser = deleteUser;
window.showUserDetail = showUserDetail;
window.closeUserDetail = closeUserDetail;
window.sendNotificationInline = sendNotificationInline;
window.clearNotificationForm = clearNotificationForm;
window.filterNotifications = filterNotifications;
window.deleteNotification = deleteNotification;
window.showNotificationDetail = showNotificationDetail;
window.closeNotificationDetail = closeNotificationDetail;
window.resendNotification = resendNotification;
window.showReservationDetail = showReservationDetail;
window.closeReservationDetail = closeReservationDetail;
window.cancelReservation = cancelReservation;
window.deleteReservation = deleteReservation;

// ==================== RESERVATION DETAIL ====================
async function showReservationDetail(reservationPath) {
    const modal = document.getElementById('reservationDetailModal');
    const content = document.getElementById('reservationDetailContent');

    // Loading göster
    content.innerHTML = '<div class="p-10 text-center"><p class="text-gray-500">Yükleniyor...</p></div>';
    modal.classList.remove('hidden');

    try {
        // Firebase'den rezervasyon verisini çek
        const response = await fetch(`https://firestore.googleapis.com/v1/${reservationPath}`);
        const doc = await response.json();
        const fields = doc.fields || {};

        // Rezervasyon ID'sini path'ten al
        const reservationId = reservationPath.split('/').pop();

        // Verileri parse et
        const parkingLotName = fields.parkingLotName?.stringValue || 'Bilinmiyor';
        const parkingLotAddress = fields.parkingLotAddress?.stringValue || fields.address?.stringValue || '-';
        const vehiclePlate = fields.vehiclePlate?.stringValue || '-';
        const status = fields.status?.stringValue || 'upcoming';
        const totalPrice = fields.totalPrice?.doubleValue || fields.totalPrice?.integerValue || 0;
        const startDate = fields.startDate?.timestampValue ? new Date(fields.startDate.timestampValue) : null;
        const endDate = fields.endDate?.timestampValue ? new Date(fields.endDate.timestampValue) : null;
        const userId = fields.userId?.stringValue || '-';
        const userName = fields.userName?.stringValue || 'Kullanıcı';
        const userEmail = fields.userEmail?.stringValue || '-';
        const userPhone = fields.userPhone?.stringValue || '-';
        const createdAt = fields.createdAt?.timestampValue ? new Date(fields.createdAt.timestampValue) : null;

        // Süre hesapla
        let duration = '-';
        if (startDate && endDate) {
            const diffMs = endDate - startDate;
            const diffHours = Math.round(diffMs / (1000 * 60 * 60));
            duration = `${diffHours} Saat`;
        }

        // Durum bilgisi
        const statusInfo = getStatusInfo(status);

        // İsim baş harfleri
        const initials = userName.split(' ').map(n => n[0]).join('').toUpperCase().substring(0, 2);

        const reservationDetailHTML = `
            <div class="p-6 lg:p-8 bg-white dark:bg-gray-900">
                <!-- Breadcrumb -->
                <nav class="flex text-sm text-[#617589] dark:text-gray-400 mb-6">
                    <span>Panel</span>
                    <span class="mx-2">/</span>
                    <span>Rezervasyonlar</span>
                    <span class="mx-2">/</span>
                    <span class="text-[#111418] dark:text-gray-200 font-medium">#${reservationId.substring(0, 8)}</span>
                </nav>
                
                <!-- Header -->
                <div class="flex flex-col md:flex-row md:items-end justify-between gap-4 mb-8">
                    <div>
                        <h1 class="text-2xl md:text-3xl font-black text-[#111418] dark:text-white">Rezervasyon Detayı</h1>
                        <p class="text-[#617589] dark:text-gray-400 mt-2">#${reservationId.substring(0, 8)} numaralı rezervasyon</p>
                    </div>
                    <div class="flex items-center gap-3">
                        ${status !== 'cancelled' ? `
                        <button onclick="cancelReservation('${reservationPath}')" class="flex items-center gap-2 px-4 py-2 border border-red-300 text-red-600 rounded-lg hover:bg-red-50 font-bold text-sm transition-colors">
                            <span class="material-symbols-outlined text-[18px]">cancel</span>
                            İptal Et
                        </button>
                        ` : ''}
                    </div>
                </div>
                
                <div class="grid grid-cols-1 lg:grid-cols-3 gap-6">
                    <!-- Sol Kolon -->
                    <div class="lg:col-span-2 flex flex-col gap-6">
                        <!-- Durum Banner -->
                        <div class="flex items-center gap-4 p-5 rounded-xl ${statusInfo.bgClass}">
                            <div class="flex items-center justify-center w-12 h-12 rounded-full ${statusInfo.iconBgClass}">
                                <span class="material-symbols-outlined ${statusInfo.iconClass}">${statusInfo.icon}</span>
                            </div>
                            <div>
                                <h3 class="text-base font-bold ${statusInfo.titleClass}">${statusInfo.title}</h3>
                                <p class="text-sm ${statusInfo.textClass} mt-1">${statusInfo.description}</p>
                            </div>
                        </div>
                        
                        <!-- Rezervasyon Bilgileri -->
                        <div class="rounded-xl border border-[#e5e7eb] dark:border-gray-700 bg-white dark:bg-gray-800 overflow-hidden shadow-sm">
                            <div class="px-6 py-4 border-b border-[#e5e7eb] dark:border-gray-700 flex justify-between items-center bg-gray-50 dark:bg-gray-800/50">
                                <h3 class="font-bold text-[#111418] dark:text-white flex items-center gap-2">
                                    <span class="material-symbols-outlined text-primary">event_seat</span>
                                    Rezervasyon Bilgileri
                                </h3>
                                <span class="text-xs font-mono text-[#617589] bg-gray-100 dark:bg-gray-700 px-2 py-1 rounded">${reservationId.substring(0, 12)}</span>
                            </div>
                            <div class="p-6 grid grid-cols-1 md:grid-cols-2 gap-6">
                                <div class="flex flex-col gap-2 p-3 rounded-lg bg-gray-50 dark:bg-gray-700/50">
                                    <p class="text-sm text-[#617589] dark:text-gray-400 font-medium">Otopark</p>
                                    <p class="text-lg font-bold text-[#111418] dark:text-white">${parkingLotName}</p>
                                    <p class="text-sm text-[#617589] dark:text-gray-400">${parkingLotAddress}</p>
                                </div>
                                <div class="flex flex-col gap-2 p-3 rounded-lg bg-gray-50 dark:bg-gray-700/50">
                                    <p class="text-sm text-[#617589] dark:text-gray-400 font-medium">Süre</p>
                                    <p class="text-2xl font-black text-primary">${duration}</p>
                                    <p class="text-sm text-[#617589] dark:text-gray-400">
                                        ${startDate ? startDate.toLocaleString('tr-TR') : '-'} - ${endDate ? endDate.toLocaleString('tr-TR') : '-'}
                                    </p>
                                </div>
                            </div>
                        </div>
                        
                        <!-- Ödeme Detayları -->
                        <div class="rounded-xl border border-[#e5e7eb] dark:border-gray-700 bg-white dark:bg-gray-800 overflow-hidden shadow-sm">
                            <div class="px-6 py-4 border-b border-[#e5e7eb] dark:border-gray-700 bg-gray-50 dark:bg-gray-800/50">
                                <h3 class="font-bold text-[#111418] dark:text-white flex items-center gap-2">
                                    <span class="material-symbols-outlined text-green-600">payments</span>
                                    Ödeme Detayları
                                </h3>
                            </div>
                            <div class="p-6">
                                <div class="space-y-4">
                                    <div class="flex justify-between items-center text-sm">
                                        <span class="text-[#617589] dark:text-gray-400">Otopark Ücreti</span>
                                        <span class="font-medium text-[#111418] dark:text-white">${totalPrice.toFixed(2)} ₺</span>
                                    </div>
                                    <div class="pt-4 border-t border-[#e5e7eb] dark:border-gray-700 flex justify-between items-center">
                                        <span class="font-bold text-lg text-[#111418] dark:text-white">Toplam Tutar</span>
                                        <span class="text-2xl font-black text-primary">${totalPrice.toFixed(2)} ₺</span>
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div>
                    
                    <!-- Sağ Kolon - Müşteri Bilgileri -->
                    <div class="flex flex-col gap-6">
                        <div class="rounded-xl border border-[#e5e7eb] dark:border-gray-700 bg-white dark:bg-gray-800 overflow-hidden shadow-sm">
                            <div class="px-6 py-4 border-b border-[#e5e7eb] dark:border-gray-700 bg-gray-50 dark:bg-gray-800/50">
                                <h3 class="font-bold text-[#111418] dark:text-white">Müşteri Bilgileri</h3>
                            </div>
                            <div class="p-6 flex flex-col gap-6">
                                <div class="flex items-center gap-4">
                                    <div class="h-14 w-14 rounded-full bg-gradient-to-br from-blue-100 to-blue-50 dark:from-blue-900 dark:to-gray-800 flex items-center justify-center text-xl font-bold text-primary shadow-inner">
                                        ${initials || 'U'}
                                    </div>
                                    <div>
                                        <p class="text-lg font-bold text-[#111418] dark:text-white">${userName}</p>
                                        <p class="text-xs font-mono text-[#617589]">${userId.substring(0, 12)}</p>
                                    </div>
                                </div>
                                
                                <div class="space-y-4">
                                    <div class="flex items-center gap-3 p-2 rounded-lg bg-gray-50 dark:bg-gray-700/50">
                                        <span class="material-symbols-outlined text-[18px] text-[#617589]">mail</span>
                                        <div class="flex flex-col">
                                            <span class="text-xs text-[#617589]">E-Posta</span>
                                            <span class="text-sm font-medium text-[#111418] dark:text-white">${userEmail}</span>
                                        </div>
                                    </div>
                                    <div class="flex items-center gap-3 p-2 rounded-lg bg-gray-50 dark:bg-gray-700/50">
                                        <span class="material-symbols-outlined text-[18px] text-[#617589]">call</span>
                                        <div class="flex flex-col">
                                            <span class="text-xs text-[#617589]">Telefon</span>
                                            <span class="text-sm font-medium text-[#111418] dark:text-white">${userPhone}</span>
                                        </div>
                                    </div>
                                </div>
                            </div>
                            
                            <!-- Araç Bilgisi -->
                            <div class="px-6 py-4 border-t border-[#e5e7eb] dark:border-gray-700 bg-gray-50 dark:bg-gray-800/50">
                                <h3 class="font-bold text-[#111418] dark:text-white mb-4">Araç Bilgisi</h3>
                                <div class="bg-white dark:bg-gray-800 rounded-lg p-4 border border-gray-200 dark:border-gray-700 shadow-sm">
                                    <div class="flex items-center justify-between">
                                        <div>
                                            <p class="text-xs text-[#617589] mb-1">Plaka</p>
                                            <p class="text-xl font-black font-mono text-[#111418] dark:text-white tracking-wider">${vehiclePlate}</p>
                                        </div>
                                        <div class="h-10 w-10 rounded-full bg-gray-100 dark:bg-gray-700 flex items-center justify-center">
                                            <span class="material-symbols-outlined text-[#617589]">directions_car</span>
                                        </div>
                                    </div>
                                </div>
                            </div>
                            
                            <!-- Oluşturulma Tarihi -->
                            ${createdAt ? `
                            <div class="px-6 py-4 border-t border-[#e5e7eb] dark:border-gray-700 text-center">
                                <p class="text-xs text-[#617589]">Rezervasyon Tarihi</p>
                                <p class="text-sm font-medium text-[#111418] dark:text-white">${createdAt.toLocaleString('tr-TR')}</p>
                            </div>
                            ` : ''}
                        </div>
                    </div>
                </div>
            </div>
        `;

        content.innerHTML = reservationDetailHTML;
    } catch (error) {
        console.error('Rezervasyon detayı yüklenemedi:', error);
        content.innerHTML = '<div class="p-10 text-center text-red-500">Rezervasyon detayı yüklenemedi!</div>';
    }
}

// Durum bilgisi helper fonksiyonu
function getStatusInfo(status) {
    switch (status) {
        case 'active':
        case 'confirmed':
            return {
                bgClass: 'border border-green-200 bg-green-50 dark:bg-green-900/10 dark:border-green-900/30',
                iconBgClass: 'bg-green-100 dark:bg-green-900/30 text-green-600',
                iconClass: 'text-green-600',
                titleClass: 'text-green-900 dark:text-green-400',
                textClass: 'text-green-700 dark:text-green-500',
                icon: 'check_circle',
                title: 'Rezervasyon Aktif',
                description: 'Rezervasyon onaylandı ve kullanıma hazır.'
            };
        case 'completed':
            return {
                bgClass: 'border border-blue-200 bg-blue-50 dark:bg-blue-900/10 dark:border-blue-900/30',
                iconBgClass: 'bg-blue-100 dark:bg-blue-900/30 text-blue-600',
                iconClass: 'text-blue-600',
                titleClass: 'text-blue-900 dark:text-blue-400',
                textClass: 'text-blue-700 dark:text-blue-500',
                icon: 'task_alt',
                title: 'Rezervasyon Tamamlandı',
                description: 'Bu rezervasyon başarıyla tamamlanmıştır.'
            };
        case 'cancelled':
            return {
                bgClass: 'border border-red-200 bg-red-50 dark:bg-red-900/10 dark:border-red-900/30',
                iconBgClass: 'bg-red-100 dark:bg-red-900/30 text-red-600',
                iconClass: 'text-red-600',
                titleClass: 'text-red-900 dark:text-red-400',
                textClass: 'text-red-700 dark:text-red-500',
                icon: 'cancel',
                title: 'Rezervasyon İptal Edildi',
                description: 'Bu rezervasyon iptal edilmiştir.'
            };
        case 'upcoming':
        default:
            return {
                bgClass: 'border border-yellow-200 bg-yellow-50 dark:bg-yellow-900/10 dark:border-yellow-900/30',
                iconBgClass: 'bg-yellow-100 dark:bg-yellow-900/30 text-yellow-600',
                iconClass: 'text-yellow-600',
                titleClass: 'text-yellow-900 dark:text-yellow-400',
                textClass: 'text-yellow-700 dark:text-yellow-500',
                icon: 'schedule',
                title: 'Yaklaşan Rezervasyon',
                description: 'Bu rezervasyon henüz başlamamıştır.'
            };
    }
}

function closeReservationDetail() {
    const modal = document.getElementById('reservationDetailModal');
    modal.classList.add('hidden');
}

async function cancelReservation(reservationPath) {
    if (!confirm('Bu rezervasyonu iptal etmek istediğinizden emin misiniz?')) {
        return;
    }

    try {
        // Firebase'de durumu güncelle
        const cancelHeaders = { 'Content-Type': 'application/json' };
        if (authToken) {
            cancelHeaders['Authorization'] = `Bearer ${authToken}`;
        }

        const response = await fetch(`https://firestore.googleapis.com/v1/${reservationPath}?updateMask.fieldPaths=status`, {
            method: 'PATCH',
            headers: cancelHeaders,
            body: JSON.stringify({
                fields: {
                    status: { stringValue: 'cancelled' }
                }
            })
        });

        if (response.ok) {
            alert('✅ Rezervasyon başarıyla iptal edildi!');
            closeReservationDetail();
            loadReservations(); // Listeyi yenile
        } else {
            throw new Error('İptal işlemi başarısız');
        }
    } catch (error) {
        console.error('Rezervasyon iptal hatası:', error);
        alert('❌ Rezervasyon iptal edilemedi: ' + error.message);
    }
}
window.loadFinance = loadFinance;
window.filterFinanceTransactions = filterFinanceTransactions;
window.showFinanceUserDetail = showFinanceUserDetail;
window.closeFinanceUserDetail = closeFinanceUserDetail;
window.exportUserPayments = exportUserPayments;

// ==================== REVIEWS ====================
let allReviews = [];
let currentReviewFilter = 'all';

async function loadReviews() {
    try {
        allReviews = await fetchCollection('reviews');

        // İstatistikleri güncelle
        updateReviewStats();

        // Listeyi render et
        filterReviews();
    } catch (error) {
        console.error('Yorumlar yüklenemedi:', error);
        document.getElementById('reviewsTableBody').innerHTML = '<tr><td colspan="6" class="p-6 text-center text-red-500">Yorumlar yüklenemedi!</td></tr>';
    }
}

function updateReviewStats() {
    const total = allReviews.length;
    const pending = allReviews.filter(r => r.fields?.status?.stringValue === 'pending').length;
    const approved = allReviews.filter(r => r.fields?.status?.stringValue === 'approved').length;

    // Ortalama puan
    let avgRating = 0;
    if (total > 0) {
        const totalRating = allReviews.reduce((sum, r) => {
            return sum + (parseInt(r.fields?.rating?.integerValue) || r.fields?.rating?.doubleValue || 0);
        }, 0);
        avgRating = (totalRating / total).toFixed(1);
    }

    document.getElementById('reviewStatTotal').textContent = total;
    document.getElementById('reviewStatAvg').textContent = avgRating > 0 ? avgRating : '-';
    document.getElementById('reviewStatPending').textContent = pending;
    document.getElementById('reviewStatApproved').textContent = approved;

    // Bekleyen sayısını filter butonunda da güncelle
    const pendingCountEl = document.getElementById('pendingCount');
    if (pendingCountEl) pendingCountEl.textContent = pending;
}

function setReviewFilter(filter) {
    currentReviewFilter = filter;

    // Buton stillerini güncelle
    document.querySelectorAll('.review-filter-btn').forEach(btn => {
        btn.classList.remove('bg-[#111418]', 'dark:bg-white', 'text-white', 'dark:text-[#111418]');
        btn.classList.add('bg-[#f0f2f4]', 'dark:bg-gray-700');
        btn.querySelector('p').classList.remove('text-white', 'dark:text-[#111418]');
        btn.querySelector('p').classList.add('text-[#111418]', 'dark:text-white');
    });

    const activeBtn = document.getElementById('filter' + filter.charAt(0).toUpperCase() + filter.slice(1));
    if (activeBtn) {
        activeBtn.classList.remove('bg-[#f0f2f4]', 'dark:bg-gray-700');
        activeBtn.classList.add('bg-[#111418]', 'dark:bg-white', 'text-white', 'dark:text-[#111418]');
        activeBtn.querySelector('p').classList.remove('text-[#111418]', 'dark:text-white');
        activeBtn.querySelector('p').classList.add('text-white', 'dark:text-[#111418]');
    }

    filterReviews();
}

function filterReviews() {
    const searchInput = document.getElementById('reviewSearchInput');
    const searchTerm = searchInput ? searchInput.value.toLowerCase() : '';

    let filtered = allReviews;

    // Durum filtresi
    if (currentReviewFilter !== 'all') {
        filtered = filtered.filter(r => getFieldValue(r.fields?.status) === currentReviewFilter);
    }

    // Arama filtresi
    if (searchTerm) {
        filtered = filtered.filter(r => {
            const userName = (getFieldValue(r.fields?.userName) || '').toLowerCase();
            const parkingName = (getFieldValue(r.fields?.parkingName) || '').toLowerCase();
            const comment = (getFieldValue(r.fields?.comment) || '').toLowerCase();
            return userName.includes(searchTerm) || parkingName.includes(searchTerm) || comment.includes(searchTerm);
        });
    }

    renderReviews(filtered);
}

function renderReviews(reviews) {
    const tableBody = document.getElementById('reviewsTableBody');

    if (!reviews || reviews.length === 0) {
        tableBody.innerHTML = '<tr><td colspan="6" class="p-6 text-center text-[#617589]">Henüz yorum yok.</td></tr>';
        return;
    }

    let html = '';

    reviews.forEach(doc => {
        const fields = doc.fields || {};
        const reviewId = doc.name;
        const rating = parseInt(getFieldValue(fields.rating, 'number')) || 0;
        const comment = getFieldValue(fields.comment) || '';
        const userName = getFieldValue(fields.userName) || 'Anonim';
        const userEmail = getFieldValue(fields.userEmail) || '';
        const parkingName = getFieldValue(fields.parkingName) || '-';
        const status = getFieldValue(fields.status) || 'pending';
        const createdAtRaw = getFieldValue(fields.createdAt);
        const createdAt = createdAtRaw ? new Date(createdAtRaw) : null;

        // Yıldızlar
        let stars = '';
        for (let i = 0; i < 5; i++) {
            if (i < rating) {
                stars += '<span class="material-symbols-outlined text-[16px] fill text-yellow-500">star</span>';
            } else {
                stars += '<span class="material-symbols-outlined text-[16px] text-yellow-500">star</span>';
            }
        }

        // Durum badge
        let statusBadge = '';
        let rowClass = '';
        if (status === 'pending') {
            statusBadge = '<span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-orange-100 text-orange-800 dark:bg-orange-900/40 dark:text-orange-300">Beklemede</span>';
        } else if (status === 'approved') {
            statusBadge = '<span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-green-100 text-green-800 dark:bg-green-900/40 dark:text-green-300">Onaylandı</span>';
        } else if (status === 'rejected') {
            statusBadge = '<span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-red-100 text-red-800 dark:bg-red-900/40 dark:text-red-300">Reddedildi</span>';
            rowClass = 'bg-red-50/30 dark:bg-red-900/5';
        }

        // Tarih formatı
        let dateStr = '-';
        if (createdAt) {
            const now = new Date();
            const diffMs = now - createdAt;
            const diffHours = Math.floor(diffMs / (1000 * 60 * 60));
            const diffDays = Math.floor(diffMs / (1000 * 60 * 60 * 24));

            if (diffHours < 1) {
                dateStr = 'Az önce';
            } else if (diffHours < 24) {
                dateStr = `${diffHours} Saat önce`;
            } else if (diffDays < 7) {
                dateStr = `${diffDays} Gün önce`;
            } else {
                dateStr = createdAt.toLocaleDateString('tr-TR');
            }
        }

        // Kullanıcı avatarı
        const initials = userName.split(' ').map(n => n[0]).join('').toUpperCase().substring(0, 2);

        html += `
            <tr class="hover:bg-gray-50 dark:hover:bg-gray-800/50 transition-colors ${rowClass}">
                <td class="p-4">
                    <div class="flex items-center gap-3">
                        <div class="size-9 rounded-full bg-primary/20 flex items-center justify-center text-primary font-bold text-sm">
                            ${initials}
                        </div>
                        <div class="flex flex-col">
                            <p class="text-sm font-semibold text-[#111418] dark:text-white">${userName}</p>
                            <p class="text-xs text-[#617589]">${userEmail || '-'}</p>
                        </div>
                    </div>
                </td>
                <td class="p-4">
                    <div class="flex flex-col gap-1">
                        <p class="text-sm font-medium text-[#111418] dark:text-white">${parkingName}</p>
                        <div class="flex">${stars}</div>
                    </div>
                </td>
                <td class="p-4">
                    <p class="text-sm text-[#111418] dark:text-gray-300 line-clamp-2">
                        ${comment || '<em class="text-gray-400">Yorum yazılmamış</em>'}
                    </p>
                </td>
                <td class="p-4">
                    <p class="text-sm text-[#617589] whitespace-nowrap">${dateStr}</p>
                </td>
                <td class="p-4">
                    ${statusBadge}
                </td>
                <td class="p-4 text-right">
                    <div class="flex items-center justify-end gap-2">
                        ${status === 'pending' ? `
                            <button onclick="updateReviewStatus('${reviewId}', 'approved')" class="size-8 rounded flex items-center justify-center text-green-600 hover:bg-green-100 dark:hover:bg-green-900/30 transition" title="Onayla">
                                <span class="material-symbols-outlined text-[20px]">check</span>
                            </button>
                            <button onclick="updateReviewStatus('${reviewId}', 'rejected')" class="size-8 rounded flex items-center justify-center text-red-600 hover:bg-red-100 dark:hover:bg-red-900/30 transition" title="Reddet">
                                <span class="material-symbols-outlined text-[20px]">close</span>
                            </button>
                        ` : ''}
                        ${status === 'rejected' ? `
                            <button onclick="updateReviewStatus('${reviewId}', 'approved')" class="size-8 rounded flex items-center justify-center text-[#617589] hover:bg-gray-100 dark:hover:bg-gray-700 transition" title="Tekrar Değerlendir">
                                <span class="material-symbols-outlined text-[20px]">refresh</span>
                            </button>
                        ` : ''}
                        <button onclick="deleteReview('${reviewId}')" class="size-8 rounded flex items-center justify-center text-[#617589] hover:text-red-600 hover:bg-red-50 dark:hover:bg-red-900/20 transition" title="Sil">
                            <span class="material-symbols-outlined text-[20px]">delete</span>
                        </button>
                    </div>
                </td>
            </tr>
        `;
    });

    tableBody.innerHTML = html;
}

async function updateReviewStatus(reviewPath, newStatus) {
    try {
        const headers = { 'Content-Type': 'application/json' };
        if (authToken) {
            headers['Authorization'] = `Bearer ${authToken}`;
        }

        const response = await fetch(`https://firestore.googleapis.com/v1/${reviewPath}?updateMask.fieldPaths=status`, {
            method: 'PATCH',
            headers: headers,
            body: JSON.stringify({
                fields: {
                    status: { stringValue: newStatus }
                }
            })
        });

        if (response.ok) {
            // Sayfayı yeniden yüklemeden local veriyi güncelle
            const docIndex = allReviews.findIndex(r => r.name === reviewPath);
            if (docIndex !== -1) {
                allReviews[docIndex].fields.status = { stringValue: newStatus };
            }
            updateReviewStats();
            filterReviews();

            alert(`✅ Yorum ${newStatus === 'approved' ? 'onaylandı' : 'reddedildi'}!`);
        } else {
            const errorData = await response.json();
            console.error('API Hatası:', errorData);
            throw new Error(errorData.error?.message || 'İşlem başarısız');
        }
    } catch (error) {
        console.error('Yorum güncelleme hatası:', error);
        alert('❌ İşlem başarısız: ' + error.message);
    }
}

async function deleteReview(reviewPath) {
    if (!confirm('Bu yorumu silmek istediğinizden emin misiniz?')) {
        return;
    }

    try {
        const headers = {};
        if (authToken) {
            headers['Authorization'] = `Bearer ${authToken}`;
        }

        const response = await fetch(`https://firestore.googleapis.com/v1/${reviewPath}`, {
            method: 'DELETE',
            headers: headers
        });

        if (response.ok) {
            // Local veriden de sil
            allReviews = allReviews.filter(r => r.name !== reviewPath);
            updateReviewStats();
            filterReviews();
            alert('✅ Yorum silindi!');
        } else {
            const errorData = await response.json();
            console.error('API Hatası:', errorData);
            throw new Error(errorData.error?.message || 'Silme işlemi başarısız');
        }
    } catch (error) {
        console.error('Yorum silme hatası:', error);
        alert('❌ Yorum silinemedi: ' + error.message);
    }
}

// Window exports for reviews
window.loadReviews = loadReviews;
window.filterReviews = filterReviews;
window.setReviewFilter = setReviewFilter;
window.updateReviewStatus = updateReviewStatus;
window.deleteReview = deleteReview;

// ==================== OCCUPANCY ====================
let occupancyCurrentFilter = 'all';

async function loadOccupancy() {
    const grid = document.getElementById('occupancyGrid');
    if (!grid) return;

    grid.innerHTML = '<p class="text-[#617589] text-center col-span-full p-10">Yükleniyor...</p>';

    // allParkings zaten yüklü, onu kullan
    if (!allParkings || allParkings.length === 0) {
        await loadParkings();
    }

    updateOccupancyStats();
    filterOccupancy();
}

function updateOccupancyStats() {
    let totalCapacity = 0;
    let totalUsed = 0;
    let criticalCount = 0;

    allParkings.forEach(doc => {
        const fields = doc.fields;
        const capacity = parseInt(fields.capacity?.integerValue) || 0;
        const available = parseInt(fields.availableSpots?.integerValue) || capacity;
        const used = capacity - available;
        const percent = capacity > 0 ? Math.round((used / capacity) * 100) : 0;

        totalCapacity += capacity;
        totalUsed += used;
        if (percent >= 90) criticalCount++;
    });

    const overallPercent = totalCapacity > 0 ? Math.round((totalUsed / totalCapacity) * 100) : 0;

    document.getElementById('occupancyTotalCapacity').textContent = totalCapacity.toLocaleString('tr-TR');
    document.getElementById('occupancyTotalUsed').textContent = totalUsed.toLocaleString('tr-TR');
    document.getElementById('occupancyTotalPercent').textContent = '%' + overallPercent;
    document.getElementById('occupancyCritical').textContent = criticalCount;
}

function setOccupancyFilter(filter) {
    occupancyCurrentFilter = filter;

    // Update button styles
    document.querySelectorAll('.occupancy-filter-btn').forEach(btn => {
        btn.classList.remove('bg-[#111418]', 'dark:bg-white', 'text-white', 'dark:text-[#111418]');
        btn.classList.add('bg-[#f0f2f4]', 'dark:bg-gray-700');
        btn.querySelector('p').classList.add('text-[#111418]', 'dark:text-white');
        btn.querySelector('p').classList.remove('text-white', 'dark:text-[#111418]');
    });

    const activeBtn = document.getElementById('occupancyFilter' + filter.charAt(0).toUpperCase() + filter.slice(1));
    if (activeBtn) {
        activeBtn.classList.add('bg-[#111418]', 'dark:bg-white', 'text-white', 'dark:text-[#111418]');
        activeBtn.classList.remove('bg-[#f0f2f4]', 'dark:bg-gray-700');
        activeBtn.querySelector('p').classList.remove('text-[#111418]', 'dark:text-white');
        activeBtn.querySelector('p').classList.add('text-white', 'dark:text-[#111418]');
    }

    filterOccupancy();
}

function filterOccupancy() {
    const searchTerm = document.getElementById('occupancySearchInput')?.value.toLowerCase() || '';

    let filtered = allParkings.filter(doc => {
        const fields = doc.fields;
        const name = (fields.name?.stringValue || '').toLowerCase();
        const address = (fields.address?.stringValue || '').toLowerCase();

        const matchesSearch = name.includes(searchTerm) || address.includes(searchTerm);

        if (!matchesSearch) return false;

        const capacity = parseInt(fields.capacity?.integerValue) || 0;
        const available = parseInt(fields.availableSpots?.integerValue) || capacity;
        const used = capacity - available;
        const percent = capacity > 0 ? Math.round((used / capacity) * 100) : 0;

        if (occupancyCurrentFilter === 'critical') return percent >= 90;
        if (occupancyCurrentFilter === 'available') return percent < 50;
        return true;
    });

    renderOccupancyGrid(filtered);
}

function renderOccupancyGrid(parkings) {
    const grid = document.getElementById('occupancyGrid');
    if (!grid) return;

    if (!parkings || parkings.length === 0) {
        grid.innerHTML = '<p class="text-[#617589] text-center col-span-full p-10">Otopark bulunamadı.</p>';
        return;
    }

    let html = '';

    parkings.forEach(doc => {
        const fields = doc.fields;
        const id = doc.name.split('/').pop();
        const name = fields.name?.stringValue || 'İsimsiz';
        const address = fields.address?.stringValue || '-';
        const capacity = parseInt(fields.capacity?.integerValue) || 0;
        const available = parseInt(fields.availableSpots?.integerValue) || capacity;
        const used = capacity - available;
        const percent = capacity > 0 ? Math.round((used / capacity) * 100) : 0;

        let price = 0;
        if (fields.pricePerHour?.doubleValue) price = fields.pricePerHour.doubleValue;
        else if (fields.pricePerHour?.integerValue) price = parseInt(fields.pricePerHour.integerValue);

        // Determine status & colors
        let statusBadge, barColor, criticalStrip = '';
        if (percent >= 90) {
            statusBadge = '<span class="px-2.5 py-1 rounded-full bg-red-100 dark:bg-red-900/30 text-red-700 dark:text-red-400 text-xs font-bold border border-red-200 dark:border-red-800 animate-pulse">Dolmak Üzere</span>';
            barColor = 'bg-red-500';
            criticalStrip = '<div class="absolute top-0 left-0 w-1 h-full bg-red-500"></div>';
        } else if (percent >= 70) {
            statusBadge = '<span class="px-2.5 py-1 rounded-full bg-orange-100 dark:bg-orange-900/30 text-orange-700 dark:text-orange-400 text-xs font-bold border border-orange-200 dark:border-orange-800">Yoğun</span>';
            barColor = 'bg-orange-500';
        } else if (percent >= 50) {
            statusBadge = '<span class="px-2.5 py-1 rounded-full bg-green-100 dark:bg-green-900/30 text-green-700 dark:text-green-400 text-xs font-bold border border-green-200 dark:border-green-800">Açık</span>';
            barColor = 'bg-primary';
        } else {
            statusBadge = '<span class="px-2.5 py-1 rounded-full bg-green-100 dark:bg-green-900/30 text-green-700 dark:text-green-400 text-xs font-bold border border-green-200 dark:border-green-800">Müsait</span>';
            barColor = 'bg-green-500';
        }

        const availableClass = percent >= 90 ? 'text-red-500' : 'text-[#111418] dark:text-white';

        html += `
            <div class="group bg-white dark:bg-[#1a222b] rounded-xl border border-[#e5e7eb] dark:border-gray-700 p-5 shadow-sm hover:shadow-md transition-all hover:border-primary/50 cursor-pointer flex flex-col h-full relative overflow-hidden" onclick="showOccupancyDetail('${id}')">
                ${criticalStrip}
                <div class="flex justify-between items-start mb-4 ${criticalStrip ? 'pl-2' : ''}">
                    <div>
                        <h3 class="text-lg font-bold text-[#111418] dark:text-white group-hover:text-primary transition-colors">${name}</h3>
                        <p class="text-xs text-[#617589] mt-1 flex items-center gap-1">
                            <span class="material-symbols-outlined text-[14px]">location_on</span> ${address}
                        </p>
                    </div>
                    ${statusBadge}
                </div>
                <div class="mb-4 ${criticalStrip ? 'pl-2' : ''}">
                    <div class="flex justify-between text-sm mb-2">
                        <span class="text-[#617589] font-medium">Doluluk</span>
                        <span class="text-[#111418] dark:text-white font-bold">%${percent}</span>
                    </div>
                    <div class="h-3 w-full bg-[#f0f2f4] dark:bg-gray-700 rounded-full overflow-hidden">
                        <div class="h-full ${barColor} rounded-full transition-all" style="width: ${percent}%"></div>
                    </div>
                </div>
                <div class="grid grid-cols-2 gap-4 mb-5 ${criticalStrip ? 'pl-2' : ''}">
                    <div class="bg-[#f8f9fa] dark:bg-gray-800 p-3 rounded-lg border border-[#e5e7eb] dark:border-gray-700">
                        <p class="text-xs text-[#617589] font-medium mb-1">Boş Yer</p>
                        <p class="text-2xl font-bold ${availableClass}">${available}</p>
                    </div>
                    <div class="bg-[#f8f9fa] dark:bg-gray-800 p-3 rounded-lg border border-[#e5e7eb] dark:border-gray-700">
                        <p class="text-xs text-[#617589] font-medium mb-1">Kapasite</p>
                        <p class="text-2xl font-bold text-[#617589]">${capacity}</p>
                    </div>
                </div>
                <div class="mt-auto pt-4 border-t border-[#e5e7eb] dark:border-gray-700 flex items-center justify-between text-primary text-sm font-bold group-hover:translate-x-1 transition-transform ${criticalStrip ? 'pl-2' : ''}">
                    <span>Detayları Gör</span>
                    <span class="material-symbols-outlined">arrow_forward</span>
                </div>
            </div>
        `;
    });

    grid.innerHTML = html;
}

function showOccupancyDetail(id) {
    const parkingDoc = allParkings.find(doc => doc.name.endsWith('/' + id));
    if (!parkingDoc) return;

    const fields = parkingDoc.fields;
    const name = fields.name?.stringValue || 'İsimsiz';
    const address = fields.address?.stringValue || '-';
    const capacity = parseInt(fields.capacity?.integerValue) || 0;
    const available = parseInt(fields.availableSpots?.integerValue) || capacity;
    const used = capacity - available;
    const percent = capacity > 0 ? Math.round((used / capacity) * 100) : 0;

    let price = 0;
    if (fields.pricePerHour?.doubleValue) price = fields.pricePerHour.doubleValue;
    else if (fields.pricePerHour?.integerValue) price = parseInt(fields.pricePerHour.integerValue);

    // Hide all sections and show detail
    document.querySelectorAll('.section').forEach(s => s.style.display = 'none');
    document.getElementById('occupancyDetailSection').style.display = 'block';

    // Set content
    document.getElementById('occupancyDetailBreadcrumb').textContent = name;
    document.getElementById('occupancyDetailName').textContent = name;
    document.getElementById('occupancyDetailAddress').querySelector('span:last-child').textContent = address;
    document.getElementById('occupancyDetailPercent').textContent = '%' + percent;
    document.getElementById('occupancyDetailBar').style.width = percent + '%';
    document.getElementById('occupancyDetailAvailable').textContent = available;
    document.getElementById('occupancyDetailCapacity').textContent = capacity.toLocaleString('tr-TR');
    document.getElementById('occupancyDetailPrice').textContent = '₺' + price.toFixed(2);
    document.getElementById('occupancyDetailUsedCapacity').innerHTML = `${used.toLocaleString('tr-TR')} <span class="text-sm font-normal text-[#617589]">/ ${capacity.toLocaleString('tr-TR')}</span>`;

    // Status badge
    const statusBadge = document.getElementById('occupancyDetailStatusBadge');
    if (percent >= 90) {
        statusBadge.className = 'px-2.5 py-1 rounded-full bg-red-100 dark:bg-red-900/30 text-red-700 dark:text-red-400 text-xs font-bold border border-red-200 dark:border-red-800';
        statusBadge.textContent = 'Dolmak Üzere';
    } else if (percent >= 70) {
        statusBadge.className = 'px-2.5 py-1 rounded-full bg-orange-100 dark:bg-orange-900/30 text-orange-700 dark:text-orange-400 text-xs font-bold border border-orange-200 dark:border-orange-800';
        statusBadge.textContent = 'Yoğun';
    } else {
        statusBadge.className = 'px-2.5 py-1 rounded-full bg-green-100 dark:bg-green-900/30 text-green-700 dark:text-green-400 text-xs font-bold border border-green-200 dark:border-green-800';
        statusBadge.textContent = 'Açık';
    }

    // Available text color
    const availableEl = document.getElementById('occupancyDetailAvailable');
    if (percent >= 90) availableEl.className = 'text-lg font-bold text-red-500';
    else if (percent >= 70) availableEl.className = 'text-lg font-bold text-orange-500';
    else availableEl.className = 'text-lg font-bold text-green-500';

    // Render floors (simulated based on capacity)
    renderOccupancyFloors(capacity, available, percent);

    // Working hours
    const hoursContainer = document.getElementById('occupancyDetailHours');
    const workingHours = fields.workingHours?.mapValue?.fields;
    if (workingHours) {
        const dayLabels = {
            monday: 'Pazartesi', tuesday: 'Salı', wednesday: 'Çarşamba', thursday: 'Perşembe',
            friday: 'Cuma', saturday: 'Cumartesi', sunday: 'Pazar'
        };
        let hoursHtml = '';
        Object.keys(dayLabels).forEach(day => {
            const dayData = workingHours[day]?.mapValue?.fields;
            if (dayData) {
                const open = dayData.open?.stringValue || '-';
                const close = dayData.close?.stringValue || '-';
                const closed = dayData.closed?.booleanValue;
                hoursHtml += `
                    <div class="bg-[#f8f9fa] dark:bg-gray-800 rounded-lg p-3 text-center border border-[#e5e7eb] dark:border-gray-700">
                        <p class="text-xs font-bold text-[#617589] mb-1">${dayLabels[day]}</p>
                        <p class="text-sm font-medium text-[#111418] dark:text-white">${closed ? 'Kapalı' : open + ' - ' + close}</p>
                    </div>
                `;
            }
        });
        hoursContainer.innerHTML = hoursHtml || '<p class="text-[#617589] text-sm col-span-full">Çalışma saati bilgisi yok</p>';
    } else {
        hoursContainer.innerHTML = '<p class="text-[#617589] text-sm col-span-full">Çalışma saati bilgisi yok</p>';
    }
}

function renderOccupancyFloors(totalCapacity, totalAvailable, overallPercent) {
    const floorList = document.getElementById('occupancyFloorList');

    // Generate floors based on capacity
    const floorCount = Math.max(2, Math.min(4, Math.ceil(totalCapacity / 100)));
    const spotsPerFloor = Math.ceil(totalCapacity / floorCount);

    let remainingUsed = totalCapacity - totalAvailable;
    let floorsHtml = '';

    for (let i = 1; i <= floorCount; i++) {
        const floorCapacity = i === floorCount ? totalCapacity - (spotsPerFloor * (floorCount - 1)) : spotsPerFloor;

        // Distribute used spots (more on lower floors)
        let floorUsed;
        if (i === 1) {
            floorUsed = Math.min(floorCapacity, Math.ceil(remainingUsed * 0.5));
        } else if (i === 2) {
            floorUsed = Math.min(floorCapacity, Math.ceil(remainingUsed * 0.3));
        } else {
            floorUsed = Math.min(floorCapacity, Math.ceil(remainingUsed * 0.2));
        }
        remainingUsed -= floorUsed;

        const floorAvailable = floorCapacity - floorUsed;
        const floorPercent = floorCapacity > 0 ? Math.round((floorUsed / floorCapacity) * 100) : 0;

        let statusText, statusClass, barColor, borderColor;
        if (floorPercent >= 90) {
            statusText = 'Dolu';
            statusClass = 'text-red-500 bg-red-500/10';
            barColor = 'bg-red-500';
            borderColor = 'border-l-red-500';
        } else if (floorPercent >= 70) {
            statusText = 'Yoğun';
            statusClass = 'text-orange-500 bg-orange-500/10';
            barColor = 'bg-orange-500';
            borderColor = 'border-l-orange-500';
        } else {
            statusText = 'Müsait';
            statusClass = 'text-green-500 bg-green-500/10';
            barColor = 'bg-green-500';
            borderColor = 'border-l-green-500';
        }

        const floorNames = ['Giriş Katı', 'Ara Kat', 'Üst Kat', 'Teras'];
        const isSelected = i === 2;

        floorsHtml += `
            <div onclick="selectOccupancyFloor(${i}, ${floorCapacity}, ${floorUsed})" class="bg-white dark:bg-[#1a222b] rounded-xl border-l-4 ${borderColor} border-y border-r border-[#e5e7eb] dark:border-gray-700 p-4 shadow-sm cursor-pointer hover:shadow-md transition-all ${isSelected ? 'ring-2 ring-primary/20' : 'opacity-80 hover:opacity-100'}">
                <div class="flex justify-between items-start mb-3">
                    <div>
                        <h4 class="font-bold text-[#111418] dark:text-white text-lg">Kat P${i}</h4>
                        <p class="text-xs text-[#617589]">${floorNames[i - 1] || 'Kat ' + i}</p>
                    </div>
                    <span class="font-bold text-sm px-2 py-1 rounded ${statusClass}">${statusText}</span>
                </div>
                <div class="flex justify-between items-center mb-2">
                    <div class="flex flex-col">
                        <span class="text-xs text-[#617589]">Doluluk</span>
                        <span class="font-bold text-[#111418] dark:text-white">%${floorPercent}</span>
                    </div>
                    <div class="flex flex-col text-right">
                        <span class="text-xs text-[#617589]">Boş Yer</span>
                        <span class="font-bold ${floorPercent >= 90 ? 'text-red-500' : floorPercent >= 70 ? 'text-orange-500' : 'text-green-500'}">${floorAvailable}</span>
                    </div>
                </div>
                <div class="h-2 w-full bg-[#f0f2f4] dark:bg-gray-700 rounded-full overflow-hidden">
                    <div class="h-full ${barColor} rounded-full" style="width: ${floorPercent}%"></div>
                </div>
            </div>
        `;
    }

    floorList.innerHTML = floorsHtml;

    // Render initial parking map for floor 2
    const floor2Capacity = spotsPerFloor;
    const floor2Used = Math.ceil((totalCapacity - totalAvailable) * 0.3);
    selectOccupancyFloor(2, floor2Capacity, floor2Used);
}

function selectOccupancyFloor(floorNum, capacity, used) {
    document.getElementById('occupancySelectedFloorTitle').textContent = `Kat P${floorNum} - Detaylı Yerleşim`;
    renderParkingMap(floorNum, capacity, used);
}

function renderParkingMap(floorNum, capacity, used) {
    const mapContainer = document.getElementById('occupancyParkingMap');

    // Calculate spots per block
    const spotsPerBlock = Math.ceil(capacity / 2);
    const usedInA = Math.ceil(used * 0.6);
    const usedInB = used - usedInA;

    let aBlockHtml = '';
    let bBlockHtml = '';

    for (let i = 1; i <= Math.min(8, spotsPerBlock); i++) {
        const isUsedA = i <= usedInA;
        const isDisabled = i === 7 && floorNum <= 2; // Engelli spot
        const isEV = i === 2 && floorNum === 2; // Elektrikli spot

        if (isDisabled) {
            aBlockHtml += `<div class="aspect-[2/3] bg-primary rounded-md flex items-center justify-center text-white text-xs font-bold shadow-sm cursor-pointer hover:brightness-110 transition-all"><span class="material-symbols-outlined text-[16px]">accessible</span></div>`;
        } else {
            aBlockHtml += `<div class="aspect-[2/3] ${isUsedA ? 'bg-red-500' : 'bg-green-500 ring-2 ring-green-500/30 hover:scale-105'} rounded-md flex items-center justify-center text-white text-xs font-bold shadow-sm cursor-pointer transition-all">A${i}</div>`;
        }
    }

    for (let i = 1; i <= Math.min(8, spotsPerBlock); i++) {
        const isUsedB = i <= usedInB;
        const isEV = i === 2;

        if (isEV) {
            bBlockHtml += `<div class="aspect-[2/3] bg-orange-500 rounded-md flex items-center justify-center text-white text-xs font-bold shadow-sm cursor-pointer hover:brightness-110 transition-all"><span class="material-symbols-outlined text-[16px]">electric_bolt</span></div>`;
        } else {
            bBlockHtml += `<div class="aspect-[2/3] ${isUsedB ? 'bg-red-500' : 'bg-green-500 ring-2 ring-green-500/30 hover:scale-105'} rounded-md flex items-center justify-center text-white text-xs font-bold shadow-sm cursor-pointer transition-all">B${i}</div>`;
        }
    }

    mapContainer.innerHTML = `
        <div class="grid grid-cols-4 gap-8 h-full">
            <div class="flex flex-col gap-2">
                <h5 class="text-center font-bold text-[#617589] mb-2">A Blok</h5>
                <div class="grid grid-cols-2 gap-2">
                    ${aBlockHtml}
                </div>
            </div>
            <div class="col-span-2 flex flex-col justify-between py-4 border-x-2 border-dashed border-[#e5e7eb] dark:border-gray-700 bg-[#f8f9fa] dark:bg-gray-800/50">
                <div class="flex justify-center">
                    <span class="material-symbols-outlined text-[#cbd5e1] dark:text-gray-600 text-4xl">arrow_downward</span>
                </div>
                <div class="text-center font-bold text-3xl text-[#e2e8f0] dark:text-gray-600 tracking-[0.2em] rotate-90 whitespace-nowrap">GİRİŞ / ÇIKIŞ YOLU</div>
                <div class="flex justify-center">
                    <span class="material-symbols-outlined text-[#cbd5e1] dark:text-gray-600 text-4xl">arrow_upward</span>
                </div>
            </div>
            <div class="flex flex-col gap-2">
                <h5 class="text-center font-bold text-[#617589] mb-2">B Blok</h5>
                <div class="grid grid-cols-2 gap-2">
                    ${bBlockHtml}
                </div>
            </div>
        </div>
        <div class="absolute bottom-6 right-6 bg-white dark:bg-gray-800 p-4 rounded-lg shadow-lg border border-[#e5e7eb] dark:border-gray-700 w-64 hidden md:block">
            <div class="flex items-start gap-3">
                <span class="material-symbols-outlined text-primary mt-1">info</span>
                <div>
                    <p class="text-sm font-bold text-[#111418] dark:text-white">Park Yeri Bilgisi</p>
                    <p class="text-xs text-[#617589] mt-1">Yeşil: Boş, Kırmızı: Dolu, Mavi: Engelli, Turuncu: Elektrikli şarj</p>
                </div>
            </div>
        </div>
    `;
}

window.loadOccupancy = loadOccupancy;
window.filterOccupancy = filterOccupancy;
window.setOccupancyFilter = setOccupancyFilter;
window.showOccupancyDetail = showOccupancyDetail;
window.selectOccupancyFloor = selectOccupancyFloor;
window.renderParkingMap = renderParkingMap;
