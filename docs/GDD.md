Mày đọc qua thử quả gdd bạn tao viết xem

trông dài vcl

Dựa trên tài liệu bạn cung cấp, mình sẽ xây dựng lại GDD – Đại Việt Chiến Ký theo đúng định hướng ban đầu của bạn, thay vì sử dụng bộ thông số và cơ chế ở bản GDD trước.



Mình sẽ giữ nguyên những nền tảng quan trọng: 5 binh chủng, 3 loại địa hình, 1 kinh đô và 6 doanh trại phụ, 2 loại tài nguyên, chu kỳ 1 ngày = 6 phút và 3 điều kiện thất bại. Những phần bạn chưa quy định cụ thể như cách chiếm doanh trại, công thức chiến đấu và mức phạt khi thiếu tài nguyên sẽ được bổ sung dưới dạng đề xuất để có thể triển khai thành game.



ĐẠI VIỆT CHIẾN KÝ



GAME DESIGN DOCUMENT (GDD)



Phiên bản: 0.2 – Tái cấu trúc theo tài liệu đặc tả ban đầu

Thể loại: Chiến thuật thời gian thực (RTS)

Bối cảnh: Chiến trường Đại Việt thời phong kiến

Nền tảng dự kiến: PC trước, có thể mở rộng sang Mobile

Chế độ chơi: Đối kháng giữa hai phe, có thể bổ sung AI và Multiplayer



I. TỔNG QUAN DỰ ÁN



1. Ý tưởng cốt lõi



Đại Việt Chiến Ký là game chiến thuật thời gian thực, trong đó người chơi đóng vai trò thống lĩnh một đạo quân, tổ chức lực lượng, quản lý tài nguyên, chiếm giữ doanh trại và bảo vệ kinh đô trước các cuộc tấn công của đối phương.



Khác với những game chiến thuật chỉ tập trung vào số lượng quân và sức mạnh giao tranh, Đại Việt Chiến Ký đặt trọng tâm vào ba yếu tố:



Chiến thuật quân sự: Lựa chọn binh chủng, địa hình, đội hình và thời điểm giao chiến.



Quản lý hậu cần: Phân phối lương thực, quân nhu và duy trì khả năng chiến đấu lâu dài.



Kiểm soát lãnh thổ: Chiếm giữ doanh trại, bảo vệ tuyến tiếp tế và tổ chức tấn công kinh đô đối phương.



Người chơi không chỉ cần đánh bại quân địch mà còn phải duy trì một hệ thống quân đội có khả năng hoạt động lâu dài trên chiến trường.



2\. Mục tiêu thiết kế



Tạo ra hệ thống chiến đấu có sự khác biệt rõ ràng giữa các binh chủng.



Khiến địa hình có ảnh hưởng thực tế đến chiến thuật.



Biến lương thực và quân nhu thành yếu tố quan trọng trong chiến tranh.



Khuyến khích người chơi chia quân thành nhiều đạo quân để kiểm soát bản đồ.



Tạo ra nhiều hướng chiến thắng thay vì chỉ tiêu diệt toàn bộ quân đội đối phương.



3\. Vòng lặp gameplay chính



Chuẩn bị quân đội và tài nguyên.



Phân chia quân đến kinh đô và các doanh trại.



Điều động quân đội tiến chiếm lãnh thổ.



Giao chiến, phòng thủ hoặc phục kích.



Chiếm doanh trại và kiểm soát tài nguyên.



Tiếp tế, bổ sung quân nhu và duy trì lương thực.



Tấn công kinh đô hoặc làm suy yếu đối phương.



Đạt điều kiện chiến thắng.



II. HỆ THỐNG BINH CHỦNG



1. Danh sách binh chủng



Phiên bản đầu tiên có 5 loại binh chủng:



Bộ binh.



Kỵ binh.



Tượng binh.



Xạ thủ.



Quân tiếp tế.



Mỗi binh chủng có vai trò chiến thuật riêng. Không có binh chủng nào có thể đảm nhiệm tất cả nhiệm vụ trên chiến trường.



2\. Bảng chỉ số cơ bản



Chỉ sốBộ binhKỵ binhTượng binhXạ thủQuân tiếp tếHP12011030080100ATK182642240DEF16122585SPD3.56.52.83.23.0ASPD1.00.90.551.250RNG1.522.5120MOR100100100100100VIS8108148Lương thực tuyển quân100180350120200Quân nhu tuyển quân5013025010040Lương thực duy trì/ngày24822



Quy ước:



HP: Điểm sinh lực.



ATK: Sát thương cơ bản mỗi lần tấn công.



DEF: Khả năng giảm sát thương.



SPD: Tốc độ di chuyển, m/s.



ASPD: Số lần tấn công mỗi giây.



RNG: Tầm tấn công, mét.



MOR: Tinh thần, thang điểm 0–100.



VIS: Tầm nhìn, mét.



Lương thực tuyển quân và quân nhu tuyển quân: chi phí để tuyển một đơn vị.



Lương thực duy trì/ngày: lượng lương thực cần thiết để duy trì một đơn vị trong một ngày game.



Lưu ý: Bảng trên là chỉ số khởi điểm để xây dựng hệ thống. Cần kiểm thử trước khi chốt cân bằng. Đặc biệt, ATK của xạ thủ cần được xác nhận theo cơ chế sát thương mong muốn. Quân tiếp tế có ATK bằng 0 và không tham gia chiến đấu trực tiếp.



3\. Vai trò từng binh chủng



3.1. Bộ binh



Vai trò: Lực lượng chiến đấu chủ lực, phòng thủ và chiếm giữ doanh trại.



Đặc điểm:



Có khả năng hoạt động trên nhiều loại địa hình.



Có khả năng giữ vị trí và bảo vệ công trình.



Là lực lượng phù hợp để chiếm doanh trại.



Có thể triển khai đội hình phòng thủ.



Không có tốc độ cơ động cao như kỵ binh.



3.2. Kỵ binh



Vai trò: Cơ động, truy kích, tập kích và đánh vào hậu phương đối phương.



Đặc điểm:



Tốc độ di chuyển cao nhất trong các binh chủng chiến đấu.



Có lợi thế khi chiến đấu trên đồng bằng.



Có thể nhanh chóng tiếp cận xạ thủ và quân tiếp tế.



Bị hạn chế mạnh ở rừng rậm và đồi núi.



Không phù hợp để duy trì giao tranh kéo dài trong địa hình phức tạp.



3.3. Tượng binh



Vai trò: Lực lượng đột phá, phá vỡ đội hình và tạo áp lực trong giao tranh.



Đặc điểm:



HP và ATK cao.



Tốc độ di chuyển thấp.



Có thể gây áp lực lớn lên đội hình đối phương.



Không được hưởng hiệu ứng che giấu của rừng.



Bị hạn chế mạnh khi di chuyển qua đồi núi và rừng rậm.



Đề xuất bổ sung:



Có kỹ năng xung phong.



Khi xung phong, tăng sát thương trong một khoảng thời gian ngắn.



Có thể gây hiệu ứng hoảng loạn cho đội hình đối phương nếu va chạm thành công.



Không thể xung phong hiệu quả trong rừng hoặc địa hình quá dốc.



3.4. Xạ thủ



Vai trò: Tấn công tầm xa, bảo vệ vị trí và gây sát thương trước khi đối phương tiếp cận.



Đặc điểm:



Có tầm đánh và tầm nhìn lớn.



HP và DEF thấp.



Hiệu quả cao khi đứng tại vị trí thuận lợi.



Bị giảm hiệu quả chiến đấu trong rừng.



Cần được bộ binh hoặc công trình bảo vệ.



Đề xuất bổ sung:



Xạ thủ có lượng đạn hoặc tên hữu hạn.



Mỗi lần tấn công tiêu hao một đơn vị đạn.



Khi hết đạn, không thể tiếp tục tấn công.



Có thể bổ sung đạn tại kinh đô, doanh trại hoặc thông qua quân tiếp tế.



Số lượng đạn ban đầu và thời gian bổ sung sẽ được xác định trong giai đoạn cân bằng.



3.5. Quân tiếp tế



Vai trò: Vận chuyển và bổ sung tài nguyên cho quân đội.



Đặc điểm:



Không có khả năng tấn công.



Có tốc độ di chuyển trung bình.



Có khả năng vận chuyển lương thực và quân nhu.



Là mục tiêu quan trọng của các cuộc tập kích.



Cần được bảo vệ khi di chuyển qua khu vực nguy hiểm.



Đề xuất bổ sung:



Mỗi đơn vị tiếp tế có sức chứa riêng.



Người chơi có thể lựa chọn lượng lương thực và quân nhu mang theo.



Quân tiếp tế có thể chuyển tài nguyên giữa kinh đô, doanh trại và các đạo quân.



Nếu bị tiêu diệt, tài nguyên đang vận chuyển có thể rơi tại vị trí bị tiêu diệt để đối phương chiếm giữ.



III. HỆ THỐNG ĐỊA HÌNH



1. Tổng quan



Bản đồ chiến trường sử dụng ba loại địa hình chính:



Đồng bằng.



Rừng rậm.



Đồi núi cao.



Địa hình ảnh hưởng trực tiếp đến tốc độ di chuyển, tầm nhìn, khả năng ẩn nấp và hiệu quả chiến đấu.



2\. Đồng bằng



Đặc điểm:



Địa hình bằng phẳng, thuận lợi cho triển khai đội hình.



Không có hiệu ứng che giấu đặc biệt.



Kỵ binh được hưởng lợi thế tốc độ.



Tượng binh có thể phát huy khả năng xung phong.



Xạ thủ có thể khai thác tầm bắn hiệu quả.



Đây là địa hình phù hợp cho những trận giao chiến quy mô lớn.



3\. Rừng rậm



Đặc điểm:



Có khả năng che giấu quân đội khỏi tầm nhìn đối phương.



Hỗ trợ chiến thuật phục kích.



Kỵ binh và tượng binh bị giảm tốc độ.



Xạ thủ bị giảm đáng kể tầm bắn và sát thương.



Tượng binh không được hưởng hiệu ứng ẩn nấp.



Quy tắc đề xuất:



Quân đội trong rừng chỉ bị phát hiện khi đối phương tiến đủ gần hoặc có đơn vị trinh sát quan sát.



Đội quân phục kích được hưởng lợi thế trong đòn tấn công đầu tiên.



Khi quân đội di chuyển hoặc giao chiến, khả năng bị phát hiện tăng lên.



4\. Đồi núi cao



Đặc điểm:



Tạo lợi thế phòng thủ cho lực lượng chiếm giữ vị trí cao.



Kỵ binh và tượng binh bị giảm mạnh tốc độ.



Bộ binh ở vị trí cao giảm sát thương nhận từ xạ thủ ở vị trí thấp.



Tăng tầm quan sát khu vực xung quanh.



Quy tắc đề xuất:



Đơn vị đứng trên cao có thể quan sát xa hơn đơn vị đứng ở vùng thấp.



Đòn đánh từ vị trí cao xuống vị trí thấp có thể được hưởng lợi thế.



Đơn vị phòng thủ trên cao được giảm sát thương nhận vào theo một tỷ lệ xác định trong giai đoạn cân bằng.



5\. Bảng hệ số địa hình đề xuất



Các hệ số dưới đây là giá trị khởi điểm để lập trình và kiểm thử.



Địa hìnhBộ binhKỵ binhTượng binhXạ thủTiếp tếĐồng bằng1.01.01.01.01.0Rừng rậm0.850.550.500.800.75Đồi núi0.800.400.350.750.65



Công thức:



Tốc độ thực tế = SPD cơ bản × Hệ số địa hình.



Ví dụ: Kỵ binh có SPD cơ bản 6.5 m/s. Khi di chuyển trong rừng với hệ số 0.55:



6.5 × 0.55 = 3.575 m/s.



IV. HỆ THỐNG KINH ĐÔ VÀ DOANH TRẠI



1. Cấu trúc bản đồ



Mỗi người chơi sở hữu:



1 kinh đô.



6 doanh trại phụ.



Tổng cộng có 7 vị trí chiến lược cho mỗi phe.



Bản đồ được thiết kế theo phong cách chiến thuật MOBA ba tuyến đường, nhưng có quy mô chiến trường rộng hơn và có địa hình tự nhiên phân bố xuyên suốt bản đồ.



Các tuyến đường chính kết nối các khu vực quan trọng. Người chơi có thể lựa chọn tiến công trực tiếp, đi đường vòng qua rừng hoặc kiểm soát các vị trí cao.



2\. Kinh đô



Kinh đô là căn cứ trung tâm và nơi đặt vua.



Chức năng:



Lưu trữ lương thực không giới hạn.



Lưu trữ quân nhu không giới hạn.



Quản lý quân đội.



Tuyển quân và tổ chức lực lượng.



Bố trí quân phòng thủ.



Là nơi xuất phát của các đạo quân.



Là mục tiêu chiến lược quan trọng nhất.



Điều kiện thất bại:



Vua bị tiêu diệt.



Vua bị đối phương bắt giữ.



Đề xuất cơ chế bảo vệ:



Kinh đô có tường thành, cổng thành và khu vực trung tâm.



Đối phương phải vượt qua hệ thống phòng thủ mới có thể tiếp cận vua.



Người chơi có thể bố trí quân bảo vệ bên trong kinh đô.



3\. Doanh trại phụ



Mỗi người chơi có 6 doanh trại phụ.



Chức năng:



Cung cấp tầm nhìn trong khu vực xung quanh.



Lưu trữ lương thực.



Lưu trữ quân nhu.



Là vị trí tập kết và đóng quân.



Hỗ trợ tiếp tế cho quân đội.



Là điểm chiến lược để kiểm soát bản đồ.



Mỗi doanh trại có giới hạn lưu trữ riêng.



Đề xuất ban đầu:



Sức chứa lương thực: 5.000 đơn vị.



Sức chứa quân nhu: 5.000 đơn vị.



Các giá trị này có thể thay đổi theo cấp độ doanh trại.



4\. Cơ chế chiếm doanh trại



Để chiếm một doanh trại, người chơi cần:



Đưa quân đội đến khu vực doanh trại.



Đánh bại hoặc đẩy lùi lực lượng phòng thủ.



Đưa quân vào khu vực chiếm đóng.



Duy trì quyền kiểm soát trong một khoảng thời gian nhất định.



Đề xuất thời gian chiếm đóng: 60 giây thực tế.



Quy tắc:



Nếu đối phương đưa quân vào khu vực chiếm đóng, tiến trình bị tạm dừng hoặc tranh chấp.



Khi hoàn tất chiếm đóng, doanh trại chuyển quyền sở hữu.



Tài nguyên trong kho được xử lý theo quy tắc chuyển giao đã thiết lập.



Doanh trại trở thành điểm tập kết và tiếp tế của phe chiếm giữ.



5\. Điều kiện thất bại liên quan đến doanh trại



Nếu một người chơi mất quyền kiểm soát toàn bộ 6 doanh trại phụ của mình, người chơi đó lập tức thua trận.



Khi mất doanh trại, người chơi vẫn có thể tiếp tục chiến đấu nếu chưa kích hoạt điều kiện thất bại khác.



V. HỆ THỐNG TÀI NGUYÊN



Game sử dụng hai loại tài nguyên chính:



Lương thực.



Quân nhu.



Hai loại tài nguyên có chức năng riêng biệt và không thể thay thế cho nhau.



1. Lương thực



Lương thực được sử dụng để duy trì hoạt động của quân đội.



Chức năng:



Duy trì quân đội theo chu kỳ ngày.



Hỗ trợ các đạo quân hoạt động xa kinh đô.



Là tài nguyên quan trọng trong chiến tranh dài hạn.



Mỗi binh chủng có mức tiêu hao khác nhau.



Công thức:



Tổng lương thực tiêu hao/ngày = Tổng số đơn vị từng binh chủng × Mức tiêu hao lương thực/ngày của binh chủng đó.



Ví dụ:



Một đạo quân có:



100 bộ binh.



50 kỵ binh.



10 tượng binh.



100 xạ thủ.



10 quân tiếp tế.



Lượng lương thực tiêu hao mỗi ngày:



Bộ binh: 100 × 2 = 200.



Kỵ binh: 50 × 4 = 200.



Tượng binh: 10 × 8 = 80.



Xạ thủ: 100 × 2 = 200.



Quân tiếp tế: 10 × 2 = 20.



Tổng cộng: 700 lương thực/ngày.



2\. Thiếu lương thực



Khi không đủ lương thực, quân đội bắt đầu chịu ảnh hưởng tiêu cực.



Đề xuất cơ chế:



Thời gian thiếu lương thựcHiệu ứngNgày đầu tiênGiảm 10% sát thươngNgày thứ hai liên tiếpGiảm 20% sát thương và 10% tốc độNgày thứ ba liên tiếpGiảm 30% sát thương, 20% tốc độ và tinh thầnTừ ngày thứ tưTinh thần giảm mạnh, có nguy cơ tan rã



Khi được tiếp tế trở lại, hiệu ứng thiếu lương thực sẽ ngừng tăng. Quân đội cần được cung cấp đủ lương thực để phục hồi trạng thái.



3\. Quân nhu



Quân nhu phục vụ việc duy trì và khôi phục khả năng chiến đấu của quân đội.



Chức năng:



Hỗ trợ phục hồi quân lính bị thương.



Duy trì trạng thái chiến đấu sau giao tranh.



Hỗ trợ bổ sung đạn hoặc tên cho xạ thủ.



Phục vụ việc bảo dưỡng và bổ sung trang bị theo các phiên bản mở rộng.



Quy tắc ban đầu:



Sau giao tranh, những đơn vị có HP thấp hơn 85% HP tối đa được đánh dấu cần bổ sung quân nhu.



Nếu không được bổ sung quân nhu trong một ngày game, các đơn vị bị thương bắt đầu chịu suy giảm chỉ số.



Đề xuất mức phạt:



Ngày đầu tiên: giảm 5% sát thương.



Ngày thứ hai: giảm 10% sát thương và phòng thủ.



Ngày thứ ba: giảm 20% sát thương và phòng thủ.



Khi được cung cấp quân nhu, đơn vị có thể phục hồi trạng thái chiến đấu.



Lưu ý thiết kế: Quân nhu không nên tự động hồi đầy HP nếu không có quy định rõ ràng. Cần tách biệt lượng quân nhu tiêu hao, lượng HP hồi phục và số binh lính bị thương để tránh việc người chơi có thể hồi phục quân đội vô hạn chỉ bằng cách tích trữ tài nguyên.



4\. Lưu trữ và vận chuyển tài nguyên



Tài nguyên được lưu trữ tại:



Kinh đô.



6 doanh trại phụ.



Quân tiếp tế đang vận chuyển.



Quy tắc:



Kinh đô không giới hạn sức chứa.



Doanh trại phụ có giới hạn sức chứa.



Quân tiếp tế có giới hạn vận chuyển.



Người chơi có thể điều chuyển tài nguyên giữa các địa điểm.



Tuyến vận chuyển có thể bị quân địch tập kích.



VI. HỆ THỐNG THỜI GIAN



1. Quy đổi thời gian



1 ngày trong game = 6 phút thời gian thực.



1 ngày game = 360 giây thực tế.



2\. Các hệ thống phụ thuộc thời gian



Khi kết thúc mỗi ngày game, hệ thống thực hiện:



Tính toán lượng lương thực tiêu hao.



Kiểm tra lượng lương thực còn lại.



Kiểm tra tình trạng quân nhu.



Cập nhật hiệu ứng thiếu lương thực.



Cập nhật hiệu ứng thiếu quân nhu.



Cập nhật trạng thái tinh thần quân đội.



Đồng bộ chu kỳ ngày và đêm.



3\. Chu kỳ ngày và đêm



Đề xuất:



Ban ngày: tầm nhìn bình thường.



Ban đêm: giảm tầm nhìn của các đơn vị.



Một số hoạt động phục kích có thể hiệu quả hơn vào ban đêm.



Chu kỳ ngày đêm phải sử dụng chung một bộ đếm thời gian với hệ thống tài nguyên, tránh tình trạng mỗi hệ thống tự tính thời gian riêng.



VII. GIAI ĐOẠN CHUẨN BỊ VÀ BỐ TRÍ QUÂN ĐỘI



1. Giai đoạn chuẩn bị



Khi bắt đầu trận đấu, người chơi bước vào giai đoạn chuẩn bị trước khi chiến trường chính thức hoạt động.



Trong giai đoạn này, người chơi có thể:



Lựa chọn số lượng từng binh chủng.



Phân bổ lương thực.



Phân bổ quân nhu.



Chia quân thành các đạo quân.



Bố trí quân tại kinh đô và 6 doanh trại.



Lựa chọn vị trí phòng thủ.



Xác định lực lượng cơ động.



Lập kế hoạch tấn công và phòng thủ.



2\. Chia quân thành các đạo quân



Người chơi có thể tổ chức quân đội thành nhiều đạo quân độc lập.



Mỗi đạo quân có thể bao gồm một hoặc nhiều loại binh chủng.



Ví dụ:



Đạo quân 1: Bộ binh và xạ thủ, chuyên phòng thủ.



Đạo quân 2: Kỵ binh, chuyên cơ động và tập kích.



Đạo quân 3: Tượng binh và bộ binh, chuyên đột phá.



Đạo quân 4: Quân tiếp tế, vận chuyển tài nguyên.



3\. Điều khiển quân đội



Các lệnh cơ bản:



Di chuyển: Đưa quân đến vị trí được chọn.



Tấn công: Tấn công quân đội hoặc công trình đối phương.



Phòng thủ: Giữ vị trí và tự động giao chiến với đối phương trong phạm vi.



Rút lui: Rời khỏi khu vực giao tranh.



Tiếp tế: Nhận hoặc chuyển tài nguyên.



Chiếm đóng: Tiến hành chiếm doanh trại.



Các lệnh phải được thiết kế đơn giản để người chơi có thể điều khiển nhiều đạo quân cùng lúc.



VIII. HỆ THỐNG CHIẾN ĐẤU



1. Nguyên tắc chiến đấu



Chiến đấu diễn ra tự động sau khi hai lực lượng tiếp cận nhau trong phạm vi tấn công.



Người chơi quyết định:



Vị trí giao chiến.



Hướng tiếp cận.



Binh chủng tham gia.



Thời điểm tấn công.



Thời điểm rút lui.



2\. Công thức sát thương



Đề xuất công thức ban đầu:



Sát thương thực tế = ATK × Hệ số hiệu quả địa hình × Hệ số kỹ năng × Hệ số phòng thủ.



Để tránh DEF quá mạnh hoặc khiến sát thương không thể cân bằng, có thể sử dụng công thức:



Sát thương sau phòng thủ = ATK × 100 / (100 + DEF).



Đây là công thức tham khảo để lập trình. Cần kiểm thử với toàn bộ chỉ số trước khi chốt.



3\. Tốc độ tấn công



ASPD được quy ước là số lần tấn công mỗi giây.



Ví dụ:



Bộ binh: 1 đòn/giây.



Kỵ binh: 0.9 đòn/giây.



Tượng binh: 0.55 đòn/giây.



Xạ thủ: 1.25 đòn/giây.



DPS lý thuyết = Sát thương mỗi đòn × ASPD.



DPS thực tế còn phụ thuộc vào số đơn vị có thể tiếp cận mục tiêu, tầm đánh, đội hình và thời gian di chuyển.



4\. Tầm đánh



Đơn vị chỉ có thể tấn công mục tiêu khi mục tiêu nằm trong phạm vi RNG.



Nếu mục tiêu nằm ngoài tầm đánh, đơn vị phải di chuyển tiếp cận trước khi tấn công.



5\. Hiệu ứng địa hình trong giao tranh



Rừng rậm: giảm hiệu quả tấn công tầm xa của xạ thủ.



Đồi núi: tăng lợi thế phòng thủ cho lực lượng ở vị trí cao.



Đồng bằng: thuận lợi cho đội hình cơ động và xung phong.



IX. HỆ THỐNG TINH THẦN QUÂN ĐỘI



Mỗi binh chủng có chỉ số MOR cơ bản là 100.



Tinh thần thể hiện khả năng duy trì đội hình và tiếp tục chiến đấu.



Đề xuất các trạng thái:



Tinh thầnTrạng tháiHiệu ứng80–100Vững vàngHoạt động bình thường60–79Ổn địnhKhông có hình phạt40–59Dao độngGiảm nhẹ hiệu quả chiến đấu20–39Hoảng loạnGiảm sát thương và tốc độ1–19Tan rãCó nguy cơ tự động rút lui0Sụp đổKhông thể tiếp tục chiến đấu



Các yếu tố ảnh hưởng:



Thiếu lương thực.



Thiếu quân nhu.



Bị bao vây.



Bị tấn công bất ngờ.



Đạo quân chịu thương vong lớn.



Mất doanh trại gần nhất.



Bị tiêu diệt chỉ huy nếu phiên bản sau bổ sung hệ thống tướng.



X. ĐIỀU KIỆN THẮNG VÀ THUA



Một người chơi bị xử thua khi xảy ra một trong ba điều kiện:



1. Vua bị tiêu diệt hoặc bị bắt giữ



Khi vua bị tiêu diệt, người chơi lập tức thua.



Khi vua bị đối phương bắt giữ theo cơ chế chiến đấu, người chơi lập tức thua.



Đây là điều kiện kết thúc trận đấu ngay lập tức.



2\. Mất toàn bộ doanh trại phụ



Mỗi người chơi bắt đầu với 6 doanh trại.



Khi đối phương chiếm giữ toàn bộ 6 doanh trại, người chơi bị xử thua.



Việc mất doanh trại đồng nghĩa với mất toàn bộ hệ thống kiểm soát lãnh thổ phụ.



3\. Quân số còn sống giảm xuống 15%



Người chơi thua khi tổng số binh lính còn sống bằng hoặc thấp hơn 15% quân số ban đầu.



Công thức:



Tỷ lệ quân số còn sống = Tổng quân số còn sống / Tổng quân số ban đầu × 100%.



Nếu tỷ lệ nhỏ hơn hoặc bằng 15%, hệ thống kết thúc trận đấu và xác định người chiến thắng.



Quy định cần xác nhận: Quân tiếp tế có được tính vào tổng quân số xét điều kiện thất bại hay không. Đề xuất tính toàn bộ đơn vị thuộc biên chế quân đội để tránh việc người chơi lợi dụng cách phân loại binh chủng.



XI. GIAO DIỆN VÀ ĐIỀU KHIỂN



1. Giao diện chiến trường



Các thông tin cần hiển thị:



Bản đồ chiến trường.



Vị trí kinh đô.



Vị trí 6 doanh trại.



Vị trí quân đội của người chơi.



Những khu vực đã phát hiện đối phương.



Lượng lương thực.



Lượng quân nhu.



Thời gian trận đấu.



Tình trạng các doanh trại.



2\. Bảng thông tin đạo quân



Khi chọn một đạo quân, giao diện hiển thị:



Tên đạo quân.



Số lượng từng binh chủng.



Tổng HP.



Tinh thần.



Lương thực hiện có.



Quân nhu hiện có.



Tình trạng tiếp tế.



Lệnh đang thực hiện.



3\. Bản đồ chiến thuật



Người chơi có thể:



Phóng to và thu nhỏ bản đồ.



Chọn đạo quân.



Đặt lệnh di chuyển.



Đặt lệnh tấn công.



Đánh dấu vị trí phòng thủ.



Theo dõi doanh trại và tài nguyên.



XII. KIẾN TRÚC HỆ THỐNG LẬP TRÌNH



Để thuận lợi cho việc phát triển và mở rộng, game nên chia thành các hệ thống độc lập.



Hệ thốngChức năngGameManagerQuản lý trạng thái trận đấuTimeSystemQuản lý thời gian ngày đêmMapSystemQuản lý bản đồTerrainSystemQuản lý địa hìnhUnitSystemQuản lý chỉ số và trạng thái đơn vịArmySystemQuản lý các đạo quânMovementSystemXử lý di chuyểnCombatSystemXử lý giao tranhMoraleSystemQuản lý tinh thầnResourceSystemQuản lý lương thực và quân nhuSupplySystemQuản lý vận chuyển và tiếp tếBuildingSystemQuản lý kinh đô và doanh trạiCaptureSystemQuản lý chiếm đóngVisionSystemQuản lý tầm nhìn và phát hiệnVictorySystemKiểm tra điều kiện thắng thuaAIControllerĐiều khiển đối thủ máyNetworkSystemĐồng bộ Multiplayer nếu có



1. Dữ liệu cấu hình



Các thông số nên được lưu riêng để dễ điều chỉnh mà không cần sửa logic chương trình.



Các tệp dữ liệu đề xuất:



units.json: Chỉ số binh chủng.



terrain.json: Hệ số địa hình.



resources.json: Chi phí tuyển quân và duy trì.



buildings.json: Thông số kinh đô và doanh trại.



combat.json: Công thức và hệ số chiến đấu.



morale.json: Quy tắc tinh thần.



time.json: Quy đổi thời gian.



victory.json: Điều kiện thắng thua.



XIII. LỘ TRÌNH PHÁT TRIỂN



Giai đoạn 1 – Prototype chiến đấu



Mục tiêu: Tạo phiên bản có thể điều khiển và giao chiến.



Chức năng:



Bản đồ thử nghiệm.



Hai phe đối địch.



5 binh chủng.



Di chuyển.



Tấn công và phòng thủ.



Tính HP, ATK, DEF, SPD, ASPD, RNG.



Kiểm tra hiệu quả địa hình.



Giai đoạn 2 – Bản đồ chiến thuật



Chức năng:



1 kinh đô mỗi phe.



6 doanh trại mỗi phe.



Ba loại địa hình.



Hệ thống chiếm doanh trại.



Tầm nhìn và ẩn nấp.



Chia quân và điều khiển nhiều đạo quân.



Giai đoạn 3 – Hậu cần và tài nguyên



Chức năng:



Lương thực.



Quân nhu.



Tiêu hao theo ngày.



Thiếu lương thực.



Thiếu quân nhu.



Quân tiếp tế.



Vận chuyển tài nguyên.



Giai đoạn 4 – Hoàn thiện chiến thuật



Chức năng:



Tinh thần quân đội.



Phục kích.



Chu kỳ ngày đêm.



Bổ sung đạn cho xạ thủ.



Tối ưu hệ thống chiến đấu.



Cân bằng binh chủng.



Giai đoạn 5 – Hoàn thiện trận đấu



Chức năng:



Điều kiện thắng thua.



AI đối thủ.



Giao diện hoàn chỉnh.



Tối ưu hiệu năng.



Multiplayer nếu được lựa chọn.



XIV. CÁC VẤN ĐỀ CẦN CHỐT TRƯỚC KHI LẬP TRÌNH



Đây là những nội dung cần được quyết định để tránh phải sửa lại kiến trúc sau này:



Đơn vị tính quân số: Mỗi đối tượng trên bản đồ đại diện cho một binh sĩ hay một nhóm binh sĩ? Bảng HP hiện tại đang được hiểu là chỉ số của một đơn vị.



Quy mô bản đồ: SPD đang dùng m/s, vì vậy cần xác định kích thước bản đồ và khoảng cách thực tế giữa kinh đô, doanh trại.



Cách tính tài nguyên: Chi phí tuyển quân và mức duy trì hiện được hiểu là chi phí trên mỗi đơn vị binh chủng.



Quân nhu: Cần xác định lượng quân nhu tiêu hao để hồi phục một lượng HP cụ thể.



Chiếm doanh trại: Cần chốt thời gian chiếm, điều kiện tranh chấp và cách xử lý tài nguyên khi đổi chủ.



Xạ thủ: Cần xác định lượng đạn ban đầu, cơ chế nạp đạn và lượng quân nhu cần để bổ sung đạn.



Vua: Cần xác định vua là một đơn vị có thể di chuyển, một nhân vật cố định trong kinh đô hay có thể được đưa ra chiến trường.



Quân số thất bại: Cần xác định quân tiếp tế có được tính vào tổng quân số còn sống hay không.



XV. ĐỊNH HƯỚNG PHIÊN BẢN ĐẦU TIÊN



Phiên bản đầu tiên nên tập trung hoàn thiện ba hệ thống cốt lõi:



Chiến đấu: Năm binh chủng có vai trò rõ ràng, có thể di chuyển và giao chiến.



Lãnh thổ: Kinh đô và sáu doanh trại tạo thành mục tiêu chiến thuật.



Hậu cần: Lương thực và quân nhu quyết định khả năng duy trì chiến tranh.



Không nên triển khai quá nhiều tính năng nâng cao ngay từ đầu. Trước tiên cần tạo được một trận đấu hoàn chỉnh, trong đó người chơi có thể bố trí quân, tiến công, phòng thủ, chiếm doanh trại, tiếp tế và giành chiến thắng theo ba điều kiện đã thiết kế.



Kết luận: Đại Việt Chiến Ký được định hướng là một game RTS chiến thuật kết hợp quản lý hậu cần và kiểm soát lãnh thổ. Điểm khác biệt quan trọng nhất là người chơi phải cân bằng giữa sức mạnh quân sự, khả năng kiểm soát bản đồ và năng lực tiếp tế. Một đạo quân mạnh nhưng thiếu lương thực hoặc quân nhu vẫn có thể thất bại trong một cuộc chiến kéo dài.



Những điểm mình đã điều chỉnh để GDD có thể lập trình được



Có 4 vấn đề đáng chú ý trong tài liệu gốc:



Tượng binh có MOR 120 nhưng quy ước MOR tối đa là 100. Trong bản mới, mình tạm đưa về 100 để thống nhất. Nếu muốn tượng binh có tinh thần đặc biệt, nên thể hiện bằng một nội tại riêng thay vì vượt giới hạn chung.



SPD tính bằng m/s khá cao. Kỵ binh 6,5 m/s tương đương 23,4 km/h. Đây là tốc độ có thể dùng cho chuyển động chiến thuật, nhưng cần xác định kích thước bản đồ và khoảng cách giữa các doanh trại.



Quân nhu chưa có công thức hồi phục. Hiện tại mới xác định được khi nào quân cần quân nhu. Cần bổ sung lượng quân nhu tiêu hao để hồi một lượng HP cụ thể.



Chiếm doanh trại cần có quy tắc tranh chấp. Nếu không quy định rõ, hai phe có thể liên tục chiếm đi chiếm lại mà không có cơ chế xử lý ổn định.



Bước tiếp theo nên làm



Mình đề xuất chốt trước quy mô bản đồ và cách biểu diễn quân đội, vì hai yếu tố này ảnh hưởng đến gần như toàn bộ hệ thống còn lại.



1. Một đơn vị quân trên bản đồ đại diện cho điều gì?



Một binh sĩ riêng lẻ



Một nhóm quân (ví dụ 50–100 binh sĩ)



Một đạo quân lớn, hiển thị bằng biểu tượng



2\. Quy mô bản đồ mong muốn



Vừa – trận đấu ngắn, khoảng cách giữa các doanh trại không xa



Lớn – nhiều khu vực, có thể tổ chức nhiều hướng tiến công



Rất lớn – chiến trường quy mô quốc gia



3\. Góc nhìn camera



Từ trên xuống 2D



Góc nhìn isometric (3D giả lập)



3D từ trên cao



4\. Đối tượng chơi



Chơi với máy



Chơi trực tuyến với người khác



Cả chơi với máy và trực tuyến



Xác nhận để xây dựng bản thiết kế tiếp theo