# Wedding Planner Collaboration (Multi-User)

## ✅ Implementasi Selesai

### Backend (Go API)
1. **Migration `000010_add_wedding_members.sql`**
   - Tabel `wedding_members` dengan composite primary key (`wedding_id`, `user_id`)
   - Role: `owner` dan `member`
   - Migrasi otomatis owner yang sudah ada

2. **Model & Repository**
   - `WeddingMember` struct dengan relasi ke `User`
   - Method CRUD untuk member management
   - Refactor semua query dari ownership check ke membership check

3. **Service Layer**
   - `InviteMember()` - undang user via email (owner only)
   - `GetMembers()` - list semua anggota
   - `RemoveMember()` - hapus anggota (owner only)
   - Gate checks untuk memastikan requester adalah member

4. **Handler & Router**
   - `POST /api/wedding/:id/members` - invite member
   - `GET /api/wedding/:id/members` - list members
   - `DELETE /api/wedding/:id/members/:userID` - remove member

### Frontend (Flutter)
1. **Model Update**
   - `WeddingMember` class di `wedding_models.dart`
   - `members` field di `Wedding` class
   - Parsing JSON dari backend dengan nested `user` object

2. **Repository**
   - `inviteMember()` - POST invite by email
   - `getMembers()` - GET member list
   - `removeMember()` - DELETE member

3. **Provider**
   - Expose member methods ke UI layer
   - Auto refresh setelah member actions

4. **UI - Wedding Members Screen**
   - **Empty state** - call-to-action untuk undang anggota pertama
   - **Member list** - menampilkan semua anggota dengan:
     - Avatar dengan initial
     - Nama, email, role badge
     - Tanggal bergabung
     - Button hapus (kecuali owner)
   - **Invite sheet** - form undang anggota baru:
     - Input email dengan validasi
     - Info bahwa anggota akan punya akses penuh
     - Button kirim undangan

5. **Integration**
   - Button "Kelola Anggota" di AppBar wedding screen
   - Navigation ke members screen dengan parameter `weddingId` dan `members`

## Fitur
- ✅ Owner bisa undang user lain via email
- ✅ Semua anggota bisa melihat dan edit wedding planner
- ✅ Owner bisa remove anggota
- ✅ Owner tidak bisa dihapus
- ✅ User yang diundang otomatis jadi role `member`
- ✅ Real-time refresh setelah invite/remove

## Role
- **Owner**: Pembuat wedding planner, bisa edit data dan manage members
- **Member**: Anggota yang diundang, bisa edit data tapi tidak bisa manage members

## Testing
1. Buat wedding planner baru
2. Undang pasangan/keluarga via email (user harus sudah register)
3. Login sebagai user yang diundang
4. Buka wedding planner → semua data bisa dilihat dan diedit
5. Owner bisa remove member

## Next Steps (Optional)
- [ ] Notification saat diundang ke wedding planner
- [ ] Activity log: siapa yang mengubah apa
- [ ] Permission lebih granular (viewer vs editor)
- [ ] Invite via link (tanpa perlu email terdaftar)
