class VehicleRentalUI {
    constructor() {
        this.vehicles = [];
        this.selectedVehicle = null;
        this.currentRental = null;
        this.playerBankBalance = 0;
        
        this.init();
    }

    init() {
        if (document.readyState === 'loading') {
            document.addEventListener('DOMContentLoaded', () => {
                this.bindEvents();
                this.setupMessageListener();
            });
        } else {
            this.bindEvents();
            this.setupMessageListener();
        }
    }

    bindEvents() {
        const rentButton = document.getElementById('rentButton');
        if (rentButton) {
            rentButton.addEventListener('click', () => {
                this.rentVehicle();
            });
        }

        document.addEventListener('keydown', (e) => {
            if (e.key === 'Escape') {
                this.close();
            }
        });
    }

    setupMessageListener() {
        window.addEventListener('message', (event) => {
            const data = event.data;
            
            switch(data.action) {
                case 'open':
                    this.open(data.vehicles, data.currentRental, data.playerBankBalance);
                    break;
                case 'close':
                    this.close();
                    break;
                case 'updateRental':
                    this.updateRental(data.rental);
                    break;
                case 'updateTimer':
                    this.updateTimer(data.timeLeft);
                    break;
                case 'updateBankBalance':
                    this.updateBankBalance(data.balance);
                    break;
            }
        });
    }

    open(vehicles, currentRental = null, playerBankBalance = 0) {
        this.vehicles = vehicles;
        this.currentRental = currentRental;
        this.playerBankBalance = playerBankBalance;
        
        this.renderVehiclesGrid();
        this.updateRentButton();
        
        const rentalUI = document.getElementById('rental-ui');
        if (rentalUI) {
            rentalUI.classList.remove('hidden');
        }
        
        this.postMessage('playSound', { sound: 'SELECT' });
    }

    close() {
        const rentalUI = document.getElementById('rental-ui');
        if (rentalUI) {
            rentalUI.classList.add('hidden');
        }
        
        this.selectedVehicle = null;
        
        this.postMessage('close');
    }

    renderVehiclesGrid() {
        const container = document.getElementById('vehiclesGrid');
        if (!container) return;
        
        container.innerHTML = '';

        this.vehicles.forEach((vehicle, index) => {
            const vehicleItem = this.createVehicleItem(vehicle, index);
            container.appendChild(vehicleItem);
        });
    }

    createVehicleItem(vehicle, index) {
        const item = document.createElement('div');
        item.className = 'vehicle-item';
        item.dataset.vehicleIndex = index;
        item.dataset.vehicleModel = vehicle.model;
        
        item.innerHTML = `
            <div class="vehicle-image">
                <img src="assets/vehicles/${vehicle.image}" alt="${vehicle.name}" 
                     onerror="this.src='assets/vehicles/default.png'"
                     draggable="false">
            </div>
        `;

        item.addEventListener('click', () => {
            this.selectVehicle(vehicle, index);
        });

        return item;
    }

    selectVehicle(vehicle, index) {
        this.selectedVehicle = vehicle;
        
        document.querySelectorAll('.vehicle-item').forEach(item => {
            item.classList.remove('selected');
        });
        
        const selectedItem = document.querySelector(`[data-vehicle-index="${index}"]`);
        if (selectedItem) {
            selectedItem.classList.add('selected');
        }
        
        this.previewVehicle(vehicle);
        
        this.updateRentButton();
        
        this.postMessage('playSound', { sound: 'SELECT' });
    }

    previewVehicle(vehicle) {
        this.postMessage('previewVehicle', {
            model: vehicle.model,
            vehicleData: vehicle
        });
    }

    updateRentButton() {
        const rentButton = document.getElementById('rentButton');
        const rentPrice = document.getElementById('rentPrice');
        
        if (!rentButton || !rentPrice) return;
        
        if (this.selectedVehicle) {
            const totalPrice = this.selectedVehicle.price;
            const canAfford = this.playerBankBalance >= totalPrice;
            
            rentButton.disabled = !canAfford;
            rentPrice.textContent = totalPrice + '$';
            
            if (!canAfford) {
                rentButton.style.opacity = '0.5';
                rentButton.style.cursor = 'not-allowed';
            } else {
                rentButton.style.opacity = '1';
                rentButton.style.cursor = 'pointer';
            }
        } else {
            rentButton.disabled = true;
            rentPrice.textContent = '0$';
            rentButton.style.opacity = '0.5';
            rentButton.style.cursor = 'not-allowed';
        }
    }

    rentVehicle() {
        if (!this.selectedVehicle) return;
        
        const loadingOverlay = document.getElementById('loadingOverlay');
        if (loadingOverlay) {
            loadingOverlay.classList.remove('hidden');
        }
        
        this.postMessage('rentVehicle', {
            vehicle: this.selectedVehicle
        });
        
        this.postMessage('playSound', { sound: 'SELECT' });
        
        setTimeout(() => {
            this.close();
            if (loadingOverlay) {
                loadingOverlay.classList.add('hidden');
            }
        }, 2000);
    }

    updateRental(rental) {
        this.currentRental = rental;
    }

    updateTimer(timeLeft) {
    }

    updateBankBalance(balance) {
        this.playerBankBalance = balance;
        this.updateRentButton();
    }

    returnVehicle() {
        this.postMessage('returnVehicle');
        this.postMessage('playSound', { sound: 'SELECT' });
    }

    postMessage(action, data = {}) {
        fetch(`https://${GetParentResourceName()}/${action}`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
            },
            body: JSON.stringify(data)
        }).catch(() => {});
    }
}

let rentalUI;

if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', () => {
        rentalUI = new VehicleRentalUI();
    });
} else {
    rentalUI = new VehicleRentalUI();
}