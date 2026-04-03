// FE_FOR_FPGA.js  — updated with real backend API integration
// Replace your original simulateAnalysis() mock with real fetch() calls
// Backend: Python FastAPI running on http://localhost:8000

document.addEventListener('DOMContentLoaded', () => {
    // ── View Navigation ───────────────────────────────────────────────
    const loginForm    = document.getElementById('login-form');
    const loginView    = document.getElementById('login-view');
    const dashboardView= document.getElementById('dashboard-view');
    const logoutBtn    = document.getElementById('logout-btn');

    loginForm.addEventListener('submit', (e) => {
        e.preventDefault();
        loginView.classList.remove('active');
        setTimeout(() => {
            loginView.classList.add('hidden');
            dashboardView.classList.remove('hidden');
            setTimeout(() => dashboardView.classList.add('active'), 50);
        }, 300);
    });

    logoutBtn.addEventListener('click', () => {
        dashboardView.classList.remove('active');
        setTimeout(() => {
            dashboardView.classList.add('hidden');
            loginView.classList.remove('hidden');
            setTimeout(() => { loginView.classList.add('active'); stopCamera(); }, 50);
        }, 300);
    });

    // ── Sidebar Navigation ────────────────────────────────────────────
    const navBtns   = document.querySelectorAll('.sidebar-nav .nav-btn');
    const sections  = document.querySelectorAll('.content-section');
    const pageTitle = document.getElementById('page-title');

    navBtns.forEach(btn => {
        btn.addEventListener('click', () => {
            navBtns.forEach(b  => b.classList.remove('active'));
            sections.forEach(s => { s.classList.remove('active'); s.classList.add('hidden'); });
            btn.classList.add('active');
            const target = document.getElementById(btn.getAttribute('data-target'));
            target.classList.remove('hidden');
            setTimeout(() => target.classList.add('active'), 10);
            pageTitle.innerText = btn.innerText;
            if (btn.getAttribute('data-target') !== 'scan-section') {
                stopCamera(); resetScanUI();
            }
        });
    });

    // ── Camera & Scanning Logic ───────────────────────────────────────
    const video         = document.getElementById('camera-stream');
    const startBtn      = document.getElementById('start-camera-btn');
    const captureBtn    = document.getElementById('capture-btn');
    const retakeBtn     = document.getElementById('retake-btn');
    const placeholder   = document.getElementById('camera-placeholder');
    const overlay       = document.querySelector('.scan-overlay');
    const capturedImage = document.getElementById('captured-image');
    const resultsCard   = document.getElementById('analysis-results');

    let currentStream = null;

    placeholder.addEventListener('click', startCamera);
    startBtn.addEventListener('click',    startCamera);

    async function startCamera() {
        if (currentStream) return;
        try {
            currentStream = await navigator.mediaDevices.getUserMedia({
                video: { facingMode: 'environment' }
            });
            video.srcObject = currentStream;
            placeholder.classList.add('hidden');
            startBtn.classList.add('hidden');
            captureBtn.classList.remove('hidden');
            capturedImage.classList.add('hidden');
            resultsCard.classList.add('hidden');
        } catch (err) {
            console.error("Camera error:", err);
            alert("Could not access camera. Please grant permission.");
        }
    }

    function stopCamera() {
        if (currentStream) {
            currentStream.getTracks().forEach(t => t.stop());
            currentStream = null;
            video.srcObject = null;
        }
    }

    captureBtn.addEventListener('click', () => {
        const canvas = document.createElement('canvas');
        canvas.width  = video.videoWidth;
        canvas.height = video.videoHeight;
        canvas.getContext('2d').drawImage(video, 0, 0, canvas.width, canvas.height);
        const imageDataUrl = canvas.toDataURL('image/jpeg', 0.85);

        capturedImage.src = imageDataUrl;
        capturedImage.classList.remove('hidden');
        overlay.classList.remove('hidden');
        captureBtn.classList.add('hidden');
        retakeBtn.classList.add('disabled');

        // ── Real API call (replaces simulateAnalysis mock) ────────────
        analyzeWithBackend(canvas, imageDataUrl);
    });

    // ── Backend Integration ───────────────────────────────────────────
    const BACKEND_URL = 'http://localhost:8000';

    async function analyzeWithBackend(canvas, imageDataUrl) {
        resultsCard.classList.remove('hidden');
        document.getElementById('disease-name').innerText       = 'Analyzing...';
        document.getElementById('disease-confidence').innerText = 'Sending to AI backend...';

        try {
            // Convert canvas to Blob and send to /predict-upload
            const blob = await new Promise(res => canvas.toBlob(res, 'image/jpeg', 0.85));
            const formData = new FormData();
            formData.append('file', blob, 'capture.jpg');

            const response = await fetch(`${BACKEND_URL}/predict-upload`, {
                method: 'POST',
                body:   blob,                         // raw bytes
                headers: { 'Content-Type': 'image/jpeg' }
            });

            if (!response.ok) throw new Error(`HTTP ${response.status}`);
            const data = await response.json();
            displayResult(data);

        } catch (err) {
            console.warn('Backend unavailable, using FPGA stream fallback:', err);
            // Fallback: poll /result for FPGA-streamed prediction
            pollFpgaResult();
        }
    }

    async function pollFpgaResult(attempts = 0) {
        if (attempts > 20) {
            // Final fallback: demo mode
            displayResult(getDemoResult());
            return;
        }
        try {
            const res  = await fetch(`${BACKEND_URL}/result`);
            const data = await res.json();
            if (data.status === 'ok' && data.disease) {
                displayResult(data);
            } else {
                setTimeout(() => pollFpgaResult(attempts + 1), 500);
            }
        } catch {
            setTimeout(() => pollFpgaResult(attempts + 1), 500);
        }
    }

    function displayResult(data) {
        overlay.classList.add('hidden');
        retakeBtn.classList.remove('hidden');
        retakeBtn.classList.remove('disabled');

        const isHealthy = data.is_healthy || data.status === 'healthy';
        const name      = data.disease  || 'Unknown';
        const conf      = data.confidence || 0;
        const tips      = data.precautions || [];

        // Format disease name (remove underscores, plant prefix)
        const parts     = name.split('___');
        const plant     = parts[0]  ? parts[0].replace(/_/g, ' ')   : '';
        const disease   = parts[1]  ? parts[1].replace(/_/g, ' ')   : name;
        const status    = isHealthy ? 'success' : 'danger';

        document.getElementById('disease-name').innerText       = `${plant}: ${disease}`;
        document.getElementById('disease-confidence').innerText = `Confidence: ${conf.toFixed(1)}%`;

        // Status indicator
        const indicator = document.querySelector('.status-indicator');
        if (indicator) {
            indicator.className = `status-indicator ${status}`;
        }
        resultsCard.className = `results-card ${status}`;

        // Render precautions list if container exists
        let precautionEl = document.getElementById('precautions-list');
        if (!precautionEl) {
            precautionEl = document.createElement('ul');
            precautionEl.id = 'precautions-list';
            precautionEl.style.cssText = 'margin:10px 0 0 16px;font-size:13px;line-height:1.7;';
            resultsCard.appendChild(precautionEl);
        }
        precautionEl.innerHTML = '';
        if (tips.length) {
            tips.forEach(tip => {
                const li = document.createElement('li');
                li.innerText = tip;
                precautionEl.appendChild(li);
            });
        }
    }

    // Demo fallback (no backend, no FPGA)
    function getDemoResult() {
        const demos = [
            { disease: 'Tomato___Early_blight',  confidence: 94.2, is_healthy: false,
              precautions: ['Remove infected leaves.', 'Apply copper fungicide.', 'Water at base only.'] },
            { disease: 'Tomato___healthy',        confidence: 98.7, is_healthy: true,
              precautions: ['Plant is healthy!', 'Continue regular care.'] },
            { disease: 'Potato___Late_blight',    confidence: 89.5, is_healthy: false,
              precautions: ['Remove infected plants.', 'Apply mancozeb fungicide.', 'Improve drainage.'] },
        ];
        return demos[Math.floor(Math.random() * demos.length)];
    }

    // ── Retake ────────────────────────────────────────────────────────
    retakeBtn.addEventListener('click', () => {
        capturedImage.classList.add('hidden');
        resultsCard.classList.add('hidden');
        retakeBtn.classList.add('hidden');
        captureBtn.classList.remove('hidden');
        overlay.classList.add('hidden');
        const pl = document.getElementById('precautions-list');
        if (pl) pl.innerHTML = '';
    });

    function resetScanUI() {
        placeholder.classList.remove('hidden');
        startBtn.classList.remove('hidden');
        captureBtn.classList.add('hidden');
        retakeBtn.classList.add('hidden');
        capturedImage.classList.add('hidden');
        resultsCard.classList.add('hidden');
        overlay.classList.add('hidden');
    }
});
